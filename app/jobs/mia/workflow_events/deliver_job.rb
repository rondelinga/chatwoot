# frozen_string_literal: true

class Mia::WorkflowEvents::DeliverJob < ApplicationJob
  queue_as :medium

  RETRY_WAITS = [10, 30, 120, 600, 1800].freeze

  retry_on Mia::WorkflowEvents::Client::RetryableError,
           wait: ->(executions) { RETRY_WAITS.fetch(executions - 1, RETRY_WAITS.last) },
           attempts: 6

  discard_on Mia::WorkflowEvents::Client::PermanentError do |job, error|
    Rails.logger.warn("[Mia::WorkflowEvents] dropping #{job.arguments.first['event_id']}: #{error.message}")
  end

  def perform(payload)
    return unless Mia::WorkflowEvents::Config.enabled?

    Mia::WorkflowEvents::Client.deliver(payload)
  end
end
