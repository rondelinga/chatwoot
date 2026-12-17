# frozen_string_literal: true

class Mia::AgentAvailability::HeartbeatJob < ApplicationJob
  queue_as :scheduled_jobs

  def perform
    return unless Mia::AgentAvailability::Config.enabled?

    account_id = Mia::AgentAvailability::Config.account_id
    now = Time.zone.now
    Mia::AgentAvailability::Emitter.reconcile(account_id, changed_at: now)
    Mia::AgentAvailability::Emitter.enqueue_heartbeat(account_id, sent_at: now)
  end
end
