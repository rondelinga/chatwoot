require 'rails_helper'

RSpec.describe Mia::AgentAvailability::Config do
  describe '.enabled?' do
    it 'is false when env is blank' do
      with_modified_env MIA_AGENT_AVAILABILITY_WEBHOOK_URL: nil,
                        MIA_AGENT_AVAILABILITY_WEBHOOK_SECRET: nil,
                        MIA_AGENT_AVAILABILITY_ACCOUNT_ID: nil do
        expect(described_class.enabled?).to be(false)
      end
    end

    it 'is true when url, secret and account id are set' do
      with_modified_env MIA_AGENT_AVAILABILITY_WEBHOOK_URL: 'https://example.test/hook',
                        MIA_AGENT_AVAILABILITY_WEBHOOK_SECRET: 'a' * 64,
                        MIA_AGENT_AVAILABILITY_ACCOUNT_ID: '7' do
        expect(described_class.enabled?).to be(true)
        expect(described_class.enabled_for?(7)).to be(true)
        expect(described_class.enabled_for?(8)).to be(false)
      end
    end
  end
end
