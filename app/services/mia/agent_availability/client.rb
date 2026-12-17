# frozen_string_literal: true

class Mia::AgentAvailability::Client
  class RetryableError < StandardError
    attr_reader :status

    def initialize(message, status: nil)
      @status = status
      super(message)
    end
  end

  class PermanentError < StandardError; end

  PERMANENT_STATUSES = [400, 401, 413].freeze
  RETRYABLE_STATUSES = [429, 500, 502, 503, 504].freeze

  def self.deliver(payload)
    new.deliver(payload)
  end

  def deliver(payload)
    body = JSON.generate(payload)
    raise PermanentError, 'payload exceeds 16 KiB' if body.bytesize > Mia::AgentAvailability::Config::MAX_BODY_BYTES

    timestamp = Time.now.to_i.to_s
    post(body, timestamp)
  end

  private

  def post(body, timestamp)
    SafeFetch.fetch(
      Mia::AgentAvailability::Config.url,
      method: :post,
      body: body,
      headers: signed_headers(body, timestamp),
      open_timeout: Mia::AgentAvailability::Config::REQUEST_TIMEOUT,
      read_timeout: Mia::AgentAvailability::Config::REQUEST_TIMEOUT,
      validate_content_type: false
    ) { |_response| nil }
  rescue SafeFetch::HttpError => e
    raise classify_http_error(e)
  rescue Net::OpenTimeout, Net::ReadTimeout, SocketError, OpenSSL::SSL::SSLError, Errno::ECONNREFUSED,
         SafeFetch::Error => e
    raise RetryableError, e.message
  end

  def signed_headers(body, timestamp)
    secret = Mia::AgentAvailability::Config.secret
    signature = OpenSSL::HMAC.hexdigest('SHA256', secret, "#{timestamp}.#{body}")
    {
      'Content-Type' => 'application/json',
      'X-MIA-Timestamp' => timestamp,
      'X-MIA-Signature' => "v1=#{signature}"
    }
  end

  def classify_http_error(error)
    status = error.message.to_s[/\A(\d{3})\b/, 1]&.to_i
    return PermanentError.new(error.message) if PERMANENT_STATUSES.include?(status)
    return RetryableError.new(error.message, status: status) if RETRYABLE_STATUSES.include?(status) || status.to_i >= 500

    PermanentError.new(error.message)
  end
end
