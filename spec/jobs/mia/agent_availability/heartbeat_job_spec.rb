require 'rails_helper'

RSpec.describe Mia::AgentAvailability::HeartbeatJob do
  include ActiveJob::TestHelper

  let!(:account) { create(:account) }

  around do |example|
    with_modified_env(
      MIA_AGENT_AVAILABILITY_WEBHOOK_URL: 'https://example.test/hook',
      MIA_AGENT_AVAILABILITY_WEBHOOK_SECRET: 'c' * 64,
      MIA_AGENT_AVAILABILITY_ACCOUNT_ID: account.id.to_s
    ) { example.run }
  end

  it 'enqueues a heartbeat delivery' do
    create(:user, account: account, role: :agent, auto_offline: false)

    expect do
      described_class.perform_now
    end.to(have_enqueued_job(Mia::AgentAvailability::DeliverJob).with do |payload|
      payload['event'] == 'monitor.heartbeat'
    end)
  end

  it 'does nothing when the webhook is not configured' do
    with_modified_env MIA_AGENT_AVAILABILITY_WEBHOOK_URL: nil,
                      MIA_AGENT_AVAILABILITY_WEBHOOK_SECRET: nil,
                      MIA_AGENT_AVAILABILITY_ACCOUNT_ID: nil do
      expect { described_class.perform_now }.not_to have_enqueued_job(Mia::AgentAvailability::DeliverJob)
    end
  end
end
