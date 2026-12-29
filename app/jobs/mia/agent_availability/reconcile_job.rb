# frozen_string_literal: true

class Mia::AgentAvailability::ReconcileJob < ApplicationJob
  queue_as :scheduled_jobs

  def perform
    return unless Mia::AgentAvailability::Config.enabled?

    Mia::AgentAvailability::Emitter.reconcile(Mia::AgentAvailability::Config.account_id)
  end
end
