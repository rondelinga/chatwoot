module ActionCableBroadcastTokens
  private

  def account_token(account)
    "account_#{account.id}"
  end

  def contact_tokens(contact_inboxes)
    contact_inboxes.filter_map(&:pubsub_token)
  end

  def inbox_user_tokens(conversation)
    account = conversation.account
    members = conversation.inbox.members.to_a
    account_users = AccountUser.where(account_id: account.id, user_id: members.map(&:id)).index_by(&:user_id)
    allowed_members = members.select do |member|
      account_user = account_users[member.id]
      next true if account_user&.administrator?
      next true unless Conversations::AgentAccessService.restricted_agent?(account_user)

      Conversations::AgentAccessService.new(
        conversation: conversation, user: member, account: account, account_user: account_user
      ).allowed?
    end

    (allowed_members.map(&:pubsub_token) + account.administrators.pluck(:pubsub_token)).uniq
  end

  def previous_assignee_tokens(event)
    previous_assignee_id = event.data.dig(:changed_attributes, 'assignee_id')&.first
    return [] if previous_assignee_id.blank?

    User.where(id: previous_assignee_id).pluck(:pubsub_token)
  end

  # Whoever is typing does not get their own typing event
  def typing_user_tokens(conversation, user)
    tokens = inbox_user_tokens(conversation)
    user.respond_to?(:pubsub_token) ? tokens - [user.pubsub_token] : tokens
  end

  def typing_contact_inboxes(conversation, user)
    user.is_a?(Contact) ? [] : [conversation.contact_inbox]
  end

  def user_tokens(account, agents)
    agent_tokens = agents.pluck(:pubsub_token)
    admin_tokens = account.administrators.pluck(:pubsub_token)
    (agent_tokens + admin_tokens).uniq
  end

  def message_contact_inboxes(conversation, message)
    return [] if message.private? || message.activity? || conversation.contact_inbox.nil?

    session_contact_inboxes(conversation.contact_inbox)
  end

  # A verified session also reaches the contact's other verified sessions, in any inbox that still exists
  def session_contact_inboxes(contact_inbox)
    return [contact_inbox] unless contact_inbox.hmac_verified?

    contact_inbox.contact.contact_inboxes.where(hmac_verified: true).where.associated(:inbox).includes(:inbox).to_a
  end

  def broadcast_message_event(message, event_name, **extra)
    conversation = message.conversation
    widget_inboxes, client_inboxes = message_contact_inboxes(conversation, message).partition { |contact_inbox| contact_inbox.inbox.web_widget? }
    data = message.push_event_data.merge(extra)

    broadcast(conversation.account, inbox_user_tokens(conversation) + contact_tokens(client_inboxes), event_name, data,
              contact: { tokens: contact_tokens(widget_inboxes), data: message.widget_push_event_data(data) })
  end

  def broadcast_conversation_event(conversation, event_name)
    contact_inboxes = session_contact_inboxes(conversation.contact_inbox)
    # The web widget has no handler for conversation.updated
    contact_inboxes = contact_inboxes.reject { |contact_inbox| contact_inbox.inbox.web_widget? } if event_name == Events::Types::CONVERSATION_UPDATED

    broadcast(conversation.account, inbox_user_tokens(conversation), event_name, conversation.push_event_data,
              contact: { tokens: contact_tokens(contact_inboxes), data: conversation.widget_push_event_data })
  end

  def broadcast_typing_event(event, event_name)
    conversation = event.data[:conversation]
    user = event.data[:user]
    data = { conversation: conversation.push_event_data, user: user.push_event_data, is_private: event.data[:is_private] || false }

    broadcast(conversation.account, typing_user_tokens(conversation, user), event_name, data,
              contact: { tokens: contact_tokens(typing_contact_inboxes(conversation, user)),
                         data: data.merge(conversation: conversation.widget_push_event_data) })
  end

  # contact: { tokens:, data: } sends contact sessions their payload in the same job
  def broadcast(account, tokens, event_name, data, contact: {})
    contact_members = contact[:tokens].to_a
    return if tokens.blank? && contact_members.blank?

    contact_options = {}
    contact_options = { widget_members: contact_members.uniq, widget_data: broadcast_payload(account, contact[:data]) } if contact_members.present?
    ::ActionCableBroadcastJob.perform_later(tokens.uniq, event_name, broadcast_payload(account, data), **contact_options)
  end

  def broadcast_payload(account, data)
    payload = data.merge(account_id: account.id)
    # So the frondend knows who performed the action.
    # Useful in cases like conversation assignment for generating a notification with assigner name.
    payload[:performer] = Current.user&.push_event_data if Current.user.present?
    payload
  end
end
