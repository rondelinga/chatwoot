require 'rails_helper'

RSpec.describe Mia::AgentAvailability::DeliverJob do
  let(:payload) do
    {
      'event' => 'agent.availability_changed',
      'event_id' => 'av-12-1',
      'account_id' => 7,
      'agent_id' => 12,
      'availability_status' => 'online',
      'changed_at' => '2026-12-02T14:14:57.123Z'
    }
  end

  around do |example|
    with_modified_env(
      MIA_AGENT_AVAILABILITY_WEBHOOK_URL: 'https://example.test/hook',
      MIA_AGENT_AVAILABILITY_WEBHOOK_SECRET: 'd' * 64,
      MIA_AGENT_AVAILABILITY_ACCOUNT_ID: '7'
    ) { example.run }
  end

  it 'delivers the payload' do
    expect(Mia::AgentAvailability::Client).to receive(:deliver).with(payload)
    described_class.perform_now(payload)
  end

  it 'does not deliver when the webhook is not configured' do
    with_modified_env MIA_AGENT_AVAILABILITY_WEBHOOK_URL: nil,
                      MIA_AGENT_AVAILABILITY_WEBHOOK_SECRET: nil,
                      MIA_AGENT_AVAILABILITY_ACCOUNT_ID: nil do
      expect(Mia::AgentAvailability::Client).not_to receive(:deliver)
      described_class.perform_now(payload)
    end
  end
end
