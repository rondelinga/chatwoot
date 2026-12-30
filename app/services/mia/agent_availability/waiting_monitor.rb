# frozen_string_literal: true

module Mia::AgentAvailability::WaitingMonitor
  MAX_CONVERSATIONS = 60
  PLAYER_ID_ATTRIBUTE = 'user_id'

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
    rows = waiting_rows(heartbeat['account_id'], inbox_ids)

    {
      'event' => 'monitor.waiting',
      'event_id' => heartbeat['event_id'],
      'account_id' => heartbeat['account_id'],
      'sent_at' => Time.zone.now.utc.iso8601(3),
      'inbox_ids' => inbox_ids,
      'conversations' => rows.first(MAX_CONVERSATIONS),
      'truncated' => rows.size > MAX_CONVERSATIONS
    }
  end

  def waiting_rows(account_id, inbox_ids)
    Conversation.open
                .where(account_id: account_id, inbox_id: inbox_ids)
                .where.not(waiting_since: nil)
                .order(:waiting_since, :id)
                .limit(MAX_CONVERSATIONS + 1)
                .left_joins(:contact)
                .pluck(:display_id, :inbox_id, :waiting_since, :assignee_id, player_id_column)
                .map { |row| conversation_row(*row) }
  end

  # ->> returns text, so a number attribute is also sent as a string
  def player_id_column
    Arel::Nodes::InfixOperation.new('->>', Contact.arel_table[:custom_attributes], Arel::Nodes.build_quoted(PLAYER_ID_ATTRIBUTE))
  end

  def conversation_row(display_id, inbox_id, waiting_since, assignee_id, player_id)
    {
      'conversation_id' => display_id,
      'inbox_id' => inbox_id,
      'waiting_since' => waiting_since.utc.iso8601,
      'assignee_id' => assignee_id,
      'player_id' => player_id.to_s.strip.presence
    }
  end
end
