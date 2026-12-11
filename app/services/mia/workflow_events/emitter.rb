# frozen_string_literal: true

module Mia::WorkflowEvents::Emitter
  ALLOWED_STATUSES = %w[open resolved pending snoozed].freeze

  module_function

  def conversation_created(conversation, occurred_at: Time.zone.now)
    enqueue('conversation_created', conversation, occurred_at)
  end

  def conversation_status_changed(conversation, occurred_at: Time.zone.now)
    enqueue('conversation_status_changed', conversation, occurred_at)
  end

  def conversation_assignee_changed(conversation, occurred_at: Time.zone.now)
    enqueue('conversation_assignee_changed', conversation, occurred_at)
  end

  def enqueue(event_name, conversation, occurred_at)
    return unless Mia::WorkflowEvents::Config.enabled_for?(conversation.account_id)
    return unless ALLOWED_STATUSES.include?(conversation.status)

    changed_at = utc_millis(occurred_at)
    payload = {
      'event' => event_name,
      'event_id' => event_id(event_name, conversation, occurred_at),
      'occurred_at' => changed_at,
      'data' => {
        'conversation_id' => conversation.display_id,
        'status' => conversation.status,
        'assignee_id' => conversation.assignee_id,
        'inbox_id' => conversation.inbox_id,
        'changed_at' => changed_at
      }
    }
    Mia::WorkflowEvents::DeliverJob.perform_later(payload)
  end

  def event_id(event_name, conversation, occurred_at)
    "cw-#{event_name}-#{conversation.id}-#{epoch_millis(occurred_at)}"
  end

  def utc_millis(time)
    time.utc.iso8601(3)
  end

  def epoch_millis(time)
    (time.to_f * 1000).round
  end
end
