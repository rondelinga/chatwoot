require 'rails_helper'

RSpec.describe Mia::AgentAvailability::Emitter do
  include ActiveJob::TestHelper

  let!(:account) { create(:account) }
  let!(:agent) { create(:user, account: account, role: :agent, auto_offline: false) }
  let(:secret) { 'b' * 64 }

  around do |example|
    with_modified_env(
      MIA_AGENT_AVAILABILITY_WEBHOOK_URL: 'https://example.test/hook',
      MIA_AGENT_AVAILABILITY_WEBHOOK_SECRET: secret,
      MIA_AGENT_AVAILABILITY_ACCOUNT_ID: account.id.to_s
    ) { example.run }
  end

  before do
    Redis::Alfred.delete(Mia::AgentAvailability::Store.key(account.id))
  end

  it 'does not emit the first observed status' do
    expect do
      described_class.sync_user(account.id, agent.id)
    end.not_to have_enqueued_job(Mia::AgentAvailability::DeliverJob)
    expect(Mia::AgentAvailability::Store.get(account.id, agent.id)).to eq('online')
  end

  it 'emits when effective availability changes and keeps changed_at on the payload' do
    Mia::AgentAvailability::Store.set(account.id, agent.id, 'online')
    allow(described_class).to receive(:sync_user)
    agent.account_users.find_by!(account: account).update!(availability: :busy)
    allow(described_class).to receive(:sync_user).and_call_original
    changed_at = Time.utc(2026, 12, 2, 14, 14, 57, 123_000)

    expect do
      described_class.sync_user(account.id, agent.id, changed_at: changed_at)
    end.to have_enqueued_job(Mia::AgentAvailability::DeliverJob).with(
      {
        'event' => 'agent.availability_changed',
        'event_id' => described_class.change_event_id(agent.id, changed_at),
        'account_id' => account.id,
        'agent_id' => agent.id,
        'availability_status' => 'busy',
        'changed_at' => '2026-12-02T14:14:57.123Z'
      }
    )
  end

  it 'does not emit when the status is unchanged' do
    described_class.sync_user(account.id, agent.id)

    expect do
      described_class.sync_user(account.id, agent.id)
    end.not_to have_enqueued_job(Mia::AgentAvailability::DeliverJob)
  end

  it 'enqueues a heartbeat with agent id, status, and the full profile name' do
    sent_at = Time.utc(2026, 12, 2, 14, 15, 0)

    expect do
      described_class.enqueue_heartbeat(account.id, sent_at: sent_at)
    end.to(have_enqueued_job(Mia::AgentAvailability::DeliverJob).with do |payload|
      payload['event'] == 'monitor.heartbeat' &&
        payload['event_id'] == "hb-#{described_class.epoch_millis(sent_at)}" &&
        payload['account_id'] == account.id &&
        payload['sent_at'] == '2026-12-02T14:15:00.000Z' &&
        payload.keys == %w[event event_id account_id sent_at agents] &&
        payload['agents'].find { |row| row['agent_id'] == agent.id } == {
          'agent_id' => agent.id,
          'availability_status' => 'online',
          'name' => agent.name
        }
    end)
  end
end
