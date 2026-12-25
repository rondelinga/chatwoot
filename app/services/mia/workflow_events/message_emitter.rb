# frozen_string_literal: true

module Mia::WorkflowEvents::MessageEmitter
  MAX_TEXT_LENGTH = 2000

  module_function

  def message_created(message)
    return unless Mia::WorkflowEvents::Config.enabled_for?(message.account_id)
    return unless from_customer?(message)

    Mia::WorkflowEvents::DeliverMessageJob.perform_later(payload(message))
  end

  def from_customer?(message)
    message.incoming? && !message.private? && message.sender_type == 'Contact'
  end

  def payload(message)
    conversation = message.conversation
    {
      'event' => 'message_created',
      'event_id' => "message_created-#{message.id}",
      'occurred_at' => message.created_at.utc.iso8601,
      'data' => {
        'message_id' => message.id,
        'conversation_id' => conversation.display_id,
        'inbox_id' => message.inbox_id,
        'status' => conversation.status,
        'assignee_id' => conversation.assignee_id,
        'has_attachment' => message.attachments.exists?,
        'text' => truncate(message.content.to_s)
      }
    }
  end

  def truncate(text)
    text.encode('UTF-16LE').byteslice(0, MAX_TEXT_LENGTH * 2).encode('UTF-8', invalid: :replace, replace: '')
  end
end
