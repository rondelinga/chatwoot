require 'rails_helper'

RSpec.describe Mia::AgentAvailability::Statuses do
  let(:account) { create(:account) }

  it 'returns offline when auto-offline is on and the agent has no live presence' do
    agent = create(:user, account: account, role: :agent, auto_offline: true)
    agent.account_users.find_by!(account: account).update!(availability: :online)

    expect(described_class.for_user(account.id, agent.id)).to eq('offline')
  end

  it 'returns the chosen availability when auto-offline is off' do
    agent = create(:user, account: account, role: :agent, auto_offline: false)
    agent.account_users.find_by!(account: account).update!(availability: :busy)

    expect(described_class.for_user(account.id, agent.id)).to eq('busy')
  end

  it 'always sends the full profile name, not the display name' do
    shown = create(
      :user,
      account: account,
      role: :agent,
      auto_offline: false,
      name: 'Full Name',
      display_name: 'Shown Name',
      email: "shown-#{SecureRandom.hex(4)}@example.com"
    )
    profile = create(
      :user,
      account: account,
      role: :agent,
      auto_offline: false,
      name: 'Profile Name',
      display_name: '',
      email: "profile-#{SecureRandom.hex(4)}@example.com"
    )

    rows = described_class.snapshot(account.id).index_by { |row| row['agent_id'] }

    expect(rows[shown.id]['name']).to eq('Full Name')
    expect(rows[profile.id]['name']).to eq('Profile Name')
  end

  it 'returns the redis status when auto-offline is on and the agent is present' do
    agent = create(:user, account: account, role: :agent, auto_offline: true)
    OnlineStatusTracker.update_presence(account.id, 'User', agent.id)
    OnlineStatusTracker.set_status(account.id, agent.id, 'busy')

    expect(described_class.for_user(account.id, agent.id)).to eq('busy')
  end
end
