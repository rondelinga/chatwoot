# frozen_string_literal: true

class Mia::AgentAvailability::DeliverJob < ApplicationJob
  queue_as :medium

  RETRY_WAITS = [10, 30, 120, 600, 1800].freeze

  retry_on Mia::AgentAvailability::Client::RetryableError,
           wait: ->(executions) { RETRY_WAITS.fetch(executions - 1, RETRY_WAITS.last) },
           attempts: 6

  discard_on Mia::AgentAvailability::Client::PermanentError do |job, error|
    Rails.logger.warn("[Mia::AgentAvailability] dropping #{job.arguments.first['event_id']}: #{error.message}")
  end

  def perform(payload)
    return unless Mia::AgentAvailability::Config.enabled?

    Mia::AgentAvailability::Client.deliver(payload)
    Mia::AgentAvailability::WaitingMonitor.deliver_after(payload) if payload['event'] == 'monitor.heartbeat'
  end
end
