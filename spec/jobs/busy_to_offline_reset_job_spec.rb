require 'rails_helper'

RSpec.describe BusyToOfflineResetJob do
  let(:account) { create(:account, busy_to_offline_timeout: 30) }
  let(:agent) { create(:user, account: account, role: :agent) }
  let(:account_user) { agent.account_users.find_by!(account_id: account.id) }

  before do
    freeze_time
    account_user.update!(availability: :busy)
  end

  it 'moves the agent to offline after the timeout' do
    travel 31.minutes
    described_class.perform_now

    expect(account_user.reload).to be_offline
    expect(OnlineStatusTracker.get_status(account.id, agent.id)).to eq('offline')
  end

  it 'still resets an agent whose record changed while busy' do
    travel 20.minutes
    account_user.update!(active_at: Time.current)
    travel 11.minutes
    described_class.perform_now

    expect(account_user.reload).to be_offline
  end

  it 'does not restart the timeout when the agent leaves and comes back' do
    travel 20.minutes
    OnlineStatusTracker.update_presence(account.id, 'User', agent.id)
    travel 11.minutes
    described_class.perform_now

    expect(account_user.reload).to be_offline
  end

  it 'counts from the latest switch to busy' do
    travel 20.minutes
    account_user.update!(availability: :online)
    travel 1.minute
    account_user.update!(availability: :busy)
    travel 15.minutes
    described_class.perform_now

    expect(account_user.reload).to be_busy
  end

  it 'leaves agents busy when the account has no timeout' do
    account.update!(busy_to_offline_timeout: nil)
    travel 1.day
    described_class.perform_now

    expect(account_user.reload).to be_busy
  end
end
