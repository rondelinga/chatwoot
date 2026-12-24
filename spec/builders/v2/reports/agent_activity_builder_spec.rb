require 'rails_helper'

RSpec.describe V2::Reports::AgentActivityBuilder do
  let(:account) { create(:account) }
  let(:agent) { create(:user, account: account, role: :agent) }
  let(:started_at) { Time.zone.local(2026, 12, 24, 8, 0, 0) }
  let(:report) do
    described_class.new(account, { since: started_at.to_i, until: Time.current.to_i, user_ids: [agent.id] }).call.first
  end

  before do
    agent
    travel_to started_at
  end

  it 'does not count an agent who never opened the account' do
    OnlineStatusTracker.set_status(account.id, agent.id, 'online')
    travel 10.hours

    expect(report).to include(online_duration: 0, offline_duration: 10.hours.to_i)
  end

  it 'counts an open status until the agent was last seen' do
    OnlineStatusTracker.update_presence(account.id, 'User', agent.id)
    OnlineStatusTracker.set_status(account.id, agent.id, 'online')
    travel 4.minutes
    OnlineStatusTracker.update_presence(account.id, 'User', agent.id)
    travel 9.hours

    expect(report[:online_duration]).to eq(4.minutes.to_i)
  end

  it 'starts counting again when the agent returns' do
    OnlineStatusTracker.update_presence(account.id, 'User', agent.id)
    OnlineStatusTracker.set_status(account.id, agent.id, 'online')
    travel 2.hours
    OnlineStatusTracker.update_presence(account.id, 'User', agent.id)
    travel 3.minutes

    expect(report[:online_duration]).to eq(3.minutes.to_i)
    expect(report[:timeline].last).to include(status: 'online', duration: 3.minutes.to_i)
  end
end
