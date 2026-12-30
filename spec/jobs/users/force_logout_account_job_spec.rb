require 'rails_helper'

RSpec.describe Users::ForceLogoutAccountJob do
  let(:account) { create(:account) }
  let(:agent) { create(:user, account: account, role: :agent) }
  let(:admin) { create(:user, account: account, role: :administrator) }
  let(:outsider) { create(:user) }
  let(:super_admin) { create(:super_admin) }
  let!(:agent_bot) { create(:agent_bot, account: account) }

  before do
    [agent, admin, outsider].each do |user|
      user.create_new_auth_token
      user.save!
    end
    allow(ActionCable.server).to receive(:broadcast)
  end

  it 'signs out every user of the account and nobody else' do
    described_class.perform_now(account, super_admin, '10.0.0.1')

    expect(agent.reload.tokens).to eq({})
    expect(admin.reload.tokens).to eq({})
    expect(outsider.reload.tokens).not_to eq({})
  end

  it 'leaves bots alone' do
    bot_access_token = agent_bot.access_token.token

    described_class.perform_now(account, super_admin, '10.0.0.1')

    expect(agent_bot.reload.access_token.token).to eq(bot_access_token)
  end

  it 'keeps the session of the super admin acting on an account they belong to' do
    create(:account_user, account: account, user: super_admin)
    super_admin.create_new_auth_token
    super_admin.save!

    described_class.perform_now(account, super_admin, '10.0.0.1')

    expect(super_admin.reload.tokens).not_to eq({})
    expect(agent.reload.tokens).to eq({})
  end
end
