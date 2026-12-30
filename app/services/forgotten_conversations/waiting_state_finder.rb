# Takes conversations of one account and returns the waiting state of those that can be forgotten.
class ForgottenConversations::WaitingStateFinder
  # Only live chats: in other sources, such as email, replies take hours
  CHANNEL_TYPES = %w[Channel::WebWidget Channel::Telegram].freeze

  pattr_initialize [:account!, :conversations!]

  def perform
    trackable_conversations.filter_map { |conversation| waiting_state(conversation) }
  end

  private

  def trackable_conversations
    @trackable_conversations ||= conversations.select { |conversation| trackable?(conversation) }
  end

  def trackable?(conversation)
    inbox = conversation.inbox
    conversation.open? && conversation.assignee_id.present? && CHANNEL_TYPES.include?(inbox.channel_type) && !office_hours(inbox).closed?
  end

  def waiting_state(conversation)
    message = last_messages[conversation.id]
    return if message.blank?
    return awaiting_reply(conversation) if customer_waiting?(conversation, message)

    customer_silent(conversation, message) if sent_by_agent?(message)
  end

  # New conversations get waiting_since even when nobody but the business has written yet
  def customer_waiting?(conversation, message)
    conversation.waiting_since.present? && (message.incoming? || customer_wrote_ids.include?(conversation.id))
  end

  # The upstream rule leaves out bots, campaigns, automations and forwarded emails, but it is private in Message
  def sent_by_agent?(message)
    message.send(:human_response?)
  end

  def awaiting_reply(conversation)
    build_state(conversation, ForgottenConversations::WaitingState::AWAITING_REPLY, conversation.waiting_since)
  end

  def customer_silent(conversation, message)
    build_state(conversation, ForgottenConversations::WaitingState::CUSTOMER_SILENT, message.created_at)
  end

  # A chat that was snoozed, closed or handled by a bot starts over when it is opened
  def build_state(conversation, reason, started_at)
    since = [started_at, conversation.status_changed_at, office_hours(conversation.inbox).opened_at].compact.max
    ForgottenConversations::WaitingState.new(conversation: conversation, reason: reason, since: since)
  end

  def last_messages
    @last_messages ||= begin
      last_id = messages_of_conversation.where(message_type: [:incoming, :outgoing]).reorder(created_at: :desc, id: :desc).limit(1).select(:id)
      last_ids = trackable_scope.select(Arel::Nodes::Grouping.new(last_id.arel))
      account.messages.where(id: last_ids).includes(:sender).index_by(&:conversation_id)
    end
  end

  def customer_wrote_ids
    @customer_wrote_ids ||= trackable_scope.where(messages_of_conversation.incoming.reorder(nil).arel.exists).ids.to_set
  end

  def trackable_scope
    Conversation.where(id: trackable_conversations.map(&:id))
  end

  # Correlated with the outer conversations query, so the database reads one message per chat instead of the whole history
  def messages_of_conversation
    account.messages.where(private: false).where(Message.arel_table[:conversation_id].eq(Conversation.arel_table[:id]))
  end

  def office_hours(inbox)
    @office_hours ||= {}
    @office_hours[inbox.id] ||= ForgottenConversations::OfficeHours.new(inbox: inbox)
  end
end
