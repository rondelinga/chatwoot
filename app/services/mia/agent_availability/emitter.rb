# frozen_string_literal: true

module Mia::AgentAvailability::Emitter
  module_function

  def sync_user(account_id, user_id, changed_at: Time.zone.now)
    return unless Mia::AgentAvailability::Config.enabled_for?(account_id)

    status = Mia::AgentAvailability::Statuses.for_user(account_id, user_id)
    return if status.blank?

    last_status = Mia::AgentAvailability::Store.get(account_id, user_id)
    Mia::AgentAvailability::Store.set(account_id, user_id, status)
    return if last_status.blank? || last_status == status

    enqueue_change(account_id, user_id, status, changed_at)
  end

  def reconcile(account_id, changed_at: Time.zone.now)
    return unless Mia::AgentAvailability::Config.enabled_for?(account_id)

    Mia::AgentAvailability::Statuses.snapshot(account_id).each do |entry|
      sync_user(account_id, entry['agent_id'], changed_at: changed_at)
    end
  end

  def enqueue_heartbeat(account_id, sent_at: Time.zone.now)
    return unless Mia::AgentAvailability::Config.enabled_for?(account_id)

    agents = Mia::AgentAvailability::Statuses.snapshot(account_id)
    payload = heartbeat_payload(account_id, agents, sent_at)
    Mia::AgentAvailability::DeliverJob.perform_later(payload)
  end

  def enqueue_change(account_id, user_id, status, changed_at)
    payload = {
      'event' => 'agent.availability_changed',
      'event_id' => change_event_id(user_id, changed_at),
      'account_id' => account_id.to_i,
      'agent_id' => user_id.to_i,
      'availability_status' => status,
      'changed_at' => utc_millis(changed_at)
    }
    Mia::AgentAvailability::DeliverJob.perform_later(payload)
  end

  def heartbeat_payload(account_id, agents, sent_at)
    {
      'event' => 'monitor.heartbeat',
      'event_id' => "hb-#{epoch_millis(sent_at)}",
      'account_id' => account_id.to_i,
      'sent_at' => utc_millis(sent_at),
      'agents' => agents
    }
  end

  def change_event_id(user_id, changed_at)
    "av-#{user_id}-#{epoch_millis(changed_at)}"
  end

  def utc_millis(time)
    time.utc.iso8601(3)
  end

  def epoch_millis(time)
    (time.to_f * 1000).round
  end
end
