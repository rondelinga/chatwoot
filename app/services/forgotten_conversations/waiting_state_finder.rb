# Takes conversations of one account and returns the waiting state of those that can be forgotten.
class ForgottenConversations::WaitingStateFinder
  pattr_initialize [:account!, :conversations!]

  def perform
    trackable_conversations.filter_map { |conversation| waiting_state(conversation) }
  end

  private

  def trackable_conversations
    @trackable_conversations ||= conversations.select do |conversation|
      conversation.open? && conversation.assignee_id.present? && !office_hours(conversation.inbox).closed?
    end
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
    build_state(conversation, ForgottenConversations::WaitingState::AWAITING_REPLY, [conversation.waiting_since])
  end

  # A reopened chat starts over instead of counting the time it was closed
  def customer_silent(conversation, message)
    build_state(conversation, ForgottenConversations::WaitingState::CUSTOMER_SILENT, [message.created_at, conversation.status_changed_at])
  end

  def build_state(conversation, reason, start_times)
    since = [*start_times, office_hours(conversation.inbox).opened_at].compact.max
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
