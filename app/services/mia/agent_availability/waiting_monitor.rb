# frozen_string_literal: true

module Mia::AgentAvailability::WaitingMonitor
  MAX_CONVERSATIONS = 60

  module_function

  def deliver_after(heartbeat)
    inbox_ids = Mia::AgentAvailability::Config.waiting_inbox_ids
    return if inbox_ids.empty?
    return if Time.zone.parse(heartbeat['sent_at']) < 1.minute.ago

    Mia::AgentAvailability::Client.deliver(payload(heartbeat, inbox_ids))
  rescue StandardError => e
    Rails.logger.warn("[Mia::AgentAvailability] monitor.waiting #{heartbeat['event_id']} not accepted: #{e.message}")
  end

  def payload(heartbeat, inbox_ids)
    rows = Conversation.open
                       .where(account_id: heartbeat['account_id'], inbox_id: inbox_ids)
                       .where.not(waiting_since: nil)
                       .order(:waiting_since, :id)
                       .limit(MAX_CONVERSATIONS + 1)
                       .pluck(:display_id, :inbox_id, :waiting_since, :assignee_id)

    {
      'event' => 'monitor.waiting',
      'event_id' => heartbeat['event_id'],
      'account_id' => heartbeat['account_id'],
      'sent_at' => Time.zone.now.utc.iso8601(3),
      'inbox_ids' => inbox_ids,
      'conversations' => rows.first(MAX_CONVERSATIONS).map do |display_id, inbox_id, waiting_since, assignee_id|
        { 'conversation_id' => display_id, 'inbox_id' => inbox_id, 'waiting_since' => waiting_since.utc.iso8601, 'assignee_id' => assignee_id }
      end,
      'truncated' => rows.size > MAX_CONVERSATIONS
    }
  end
end
