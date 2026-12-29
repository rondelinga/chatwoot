# frozen_string_literal: true

class Mia::WorkflowEvents::MessageClient < Mia::WorkflowEvents::Client
  private

  def post(body, timestamp)
    timeout = Mia::WorkflowEvents::Config::REQUEST_TIMEOUT
    response = SsrfFilter.post(
      Mia::WorkflowEvents::Config.url,
      body: body,
      headers: signed_headers(body, timestamp),
      http_options: { open_timeout: timeout, read_timeout: timeout }
    )
    raise response_error(response) unless response.is_a?(Net::HTTPSuccess)
  rescue Timeout::Error, SystemCallError, IOError, SocketError, OpenSSL::SSL::SSLError, SsrfFilter::Error, Resolv::ResolvError => e
    raise RetryableError, "#{e.class}: #{e.message}"
  end

  def response_error(response)
    status = response.code.to_i
    message = "#{status} code=#{response_code(response) || 'none'}"
    return RetryableError.new(message, status: status) if [401, 429].include?(status) || status >= 500

    PermanentError.new(message)
  end

  def response_code(response)
    JSON.parse(response.body.to_s)['code']
  rescue JSON::ParserError, TypeError
    nil
  end
end
