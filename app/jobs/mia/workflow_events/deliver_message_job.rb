# frozen_string_literal: true

class Mia::WorkflowEvents::DeliverMessageJob < ApplicationJob
  queue_as :high

  self.log_arguments = false

  RETRY_WAITS = Mia::WorkflowEvents::DeliverJob::RETRY_WAITS

  retry_on Mia::WorkflowEvents::Client::RetryableError,
           wait: ->(executions) { RETRY_WAITS.fetch(executions - 1, RETRY_WAITS.last) },
           attempts: 6 do |job, error|
    Rails.logger.error("[Mia::WorkflowEvents] giving up on #{job.arguments.first['event_id']}: #{error.message}")
  end

  discard_on Mia::WorkflowEvents::Client::PermanentError do |job, error|
    Rails.logger.warn("[Mia::WorkflowEvents] dropping #{job.arguments.first['event_id']}: #{error.message}")
  end

  def perform(payload)
    return unless Mia::WorkflowEvents::Config.enabled?

    Mia::WorkflowEvents::MessageClient.deliver(payload)
  end
end
