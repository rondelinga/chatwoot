# frozen_string_literal: true

class Mia::WorkflowEventsListener < BaseListener
  def conversation_created(event)
    conversation, = extract_conversation_and_account(event)
    Mia::WorkflowEvents::Emitter.conversation_created(conversation, occurred_at: event.timestamp)
  rescue StandardError => e
    log_error('conversation_created', e)
  end

  def conversation_status_changed(event)
    conversation, = extract_conversation_and_account(event)
    Mia::WorkflowEvents::Emitter.conversation_status_changed(conversation, occurred_at: event.timestamp)
  rescue StandardError => e
    log_error('conversation_status_changed', e)
  end

  def assignee_changed(event)
    return unless human_assignee_changed?(event)

    conversation, = extract_conversation_and_account(event)
    Mia::WorkflowEvents::Emitter.conversation_assignee_changed(conversation, occurred_at: event.timestamp)
  rescue StandardError => e
    log_error('assignee_changed', e)
  end

  def message_created(event)
    message, = extract_message_and_account(event)
    Mia::WorkflowEvents::MessageEmitter.message_created(message)
  rescue StandardError => e
    log_error('message_created', e)
  end

  private

  def human_assignee_changed?(event)
    changes = event.data[:changed_attributes]
    return true if changes.blank?

    changes.key?('assignee_id') || changes.key?(:assignee_id)
  end

  def log_error(event_name, error)
    Rails.logger.error("[Mia::WorkflowEvents] failed to enqueue #{event_name}: #{error.class}: #{error.message}")
  end
end
