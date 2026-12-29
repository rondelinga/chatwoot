# frozen_string_literal: true

module Mia::AgentAvailability::Config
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
    ENV['MIA_AGENT_AVAILABILITY_WEBHOOK_URL'].to_s.strip.presence
  end

  def secret
    ENV['MIA_AGENT_AVAILABILITY_WEBHOOK_SECRET'].to_s.presence
  end

  def waiting_inbox_ids
    ENV['MIA_WAITING_MONITOR_INBOX_IDS'].to_s.split(',').filter_map { |id| Integer(id.strip, exception: false) }
  end

  def account_id
    value = ENV['MIA_AGENT_AVAILABILITY_ACCOUNT_ID'].to_s.strip
    Integer(value, exception: false)
  end
end
