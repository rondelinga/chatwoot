# frozen_string_literal: true

# Fork-only MIA conversation workflow events. Disabled until URL, secret and account id are set.
module Mia::WorkflowEvents::Config
  MAX_BODY_BYTES = 16 * 1024
  REQUEST_TIMEOUT = 10

  module_function

  def enabled?
    url.present? && secret.present? && account_id.present?
  end

  def enabled_for?(account_id)
    enabled? && account_id.to_i == self.account_id
  end

  def url
    ENV['MIA_WORKFLOW_EVENTS_WEBHOOK_URL'].to_s.strip.presence
  end

  def secret
    ENV['MIA_WORKFLOW_EVENTS_WEBHOOK_SECRET'].to_s.presence
  end

  def account_id
    value = ENV['MIA_WORKFLOW_EVENTS_ACCOUNT_ID'].to_s.strip
    Integer(value, exception: false)
  end
end
