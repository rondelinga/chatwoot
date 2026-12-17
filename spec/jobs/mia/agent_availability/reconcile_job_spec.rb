require 'rails_helper'

RSpec.describe Mia::AgentAvailability::ReconcileJob do
  include ActiveJob::TestHelper

  let!(:account) { create(:account) }
  let!(:agent) { create(:user, account: account, role: :agent, auto_offline: true) }

  around do |example|
    with_modified_env(
      MIA_AGENT_AVAILABILITY_WEBHOOK_URL: 'https://example.test/hook',
      MIA_AGENT_AVAILABILITY_WEBHOOK_SECRET: 'c' * 64,
      MIA_AGENT_AVAILABILITY_ACCOUNT_ID: account.id.to_s
    ) { example.run }
  end

  before do
    Redis::Alfred.delete(Mia::AgentAvailability::Store.key(account.id))
  end

  it 'emits offline after presence expires for an auto-offline agent' do
    OnlineStatusTracker.update_presence(account.id, 'User', agent.id)
    OnlineStatusTracker.set_status(account.id, agent.id, 'online')
    clear_enqueued_jobs
    Mia::AgentAvailability::Emitter.sync_user(account.id, agent.id)
    expect(Mia::AgentAvailability::Store.get(account.id, agent.id)).to eq('online')

    travel 1.minute do
      expect do
        described_class.perform_now
      end.to(have_enqueued_job(Mia::AgentAvailability::DeliverJob).with do |payload|
        payload['event'] == 'agent.availability_changed' &&
          payload['agent_id'] == agent.id &&
          payload['availability_status'] == 'offline'
      end)
    end
  end
end
