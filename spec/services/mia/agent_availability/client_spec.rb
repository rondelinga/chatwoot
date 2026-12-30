require 'rails_helper'

RSpec.describe Mia::AgentAvailability::Client do
  let(:url) { 'https://chat.mia.best/api/integrations/chatwoot/agent-availability' }
  let(:secret) { 'a' * 64 }
  let(:payload) do
    {
      'event' => 'agent.availability_changed',
      'event_id' => 'av-12-1764684897123',
      'account_id' => 7,
      'agent_id' => 12,
      'availability_status' => 'offline',
      'changed_at' => '2026-12-02T14:14:57.123Z'
    }
  end

  before do
    stub_const('Mia::AgentAvailability::Config::REQUEST_TIMEOUT', 10)
    allow(Mia::AgentAvailability::Config).to receive_messages(url: url, secret: secret)
    allow(Resolv).to receive(:getaddresses).and_call_original
    allow(Resolv).to receive(:getaddresses).with('chat.mia.best').and_return(['1.2.3.4'])
  end

  it 'posts the signed body and does not add extra fields' do
    freeze_time do
      timestamp = Time.now.to_i.to_s
      body = JSON.generate(payload)
      signature = OpenSSL::HMAC.hexdigest('SHA256', secret, "#{timestamp}.#{body}")

      stub_request(:post, url)
        .with(
          body: body,
          headers: {
            'Content-Type' => 'application/json',
            'X-MIA-Timestamp' => timestamp,
            'X-MIA-Signature' => "v1=#{signature}"
          }
        )
        .to_return(status: 204)

      described_class.deliver(payload)
      expect(WebMock).to(have_requested(:post, url).with { |req| JSON.parse(req.body).keys == payload.keys })
    end
  end

  it 'does not retry a 400' do
    stub_request(:post, url).to_return(status: 400, body: '{"code":"INVALID"}')

    expect { described_class.deliver(payload) }.to raise_error(described_class::PermanentError)
  end

  it 'retries a 503' do
    stub_request(:post, url).to_return(status: 503, body: '{"code":"NOT_CONFIGURED"}')

    expect { described_class.deliver(payload) }.to raise_error(described_class::RetryableError)
  end

  it 'retries a timeout' do
    stub_request(:post, url).to_timeout

    expect { described_class.deliver(payload) }.to raise_error(described_class::RetryableError)
  end
end
