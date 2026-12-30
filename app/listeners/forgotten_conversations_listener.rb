class ForgottenConversationsListener < BaseListener
  def message_created(event)
    message, account = extract_message_and_account(event)
    return unless alerts_enabled?(account) && message.public_chat_message?
    return if continues_waiting?(message)

    due_at = message.created_at + account.forgotten_chats_settings['warning_after'].minutes
    ForgottenConversations::CheckJob.set(wait_until: due_at).perform_later(message.conversation)
  end

  def assignee_changed(event)
    check_conversation(event)
  end

  def conversation_status_changed(event)
    check_conversation(event)
  end

  private

  def check_conversation(event)
    conversation, account = extract_conversation_and_account(event)
    return unless alerts_enabled?(account) && conversation.open? && conversation.assignee_id.present?

    ForgottenConversations::CheckJob.perform_later(conversation)
  end

  # Repeated customer messages do not restart the clock, the first one has already scheduled the check
  def continues_waiting?(message)
    waiting_since = message.conversation.waiting_since
    return false unless message.incoming? && waiting_since.present?

    # A new chat has waiting_since before its first message, so look for the earlier message itself
    message.conversation.messages.incoming.exists?(id: ...message.id, created_at: waiting_since..)
  end

  def alerts_enabled?(account)
    account.forgotten_chats_settings['enabled']
  end
end
