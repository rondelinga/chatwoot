require 'rails_helper'

RSpec.describe Users::ForceLogoutService do
  let(:account) { create(:account) }
  let(:other_account) { create(:account) }
  let(:user) { create(:user, account: account, role: :agent) }
  let(:super_admin) { create(:super_admin) }
  let(:service) { described_class.new(user: user, actor: super_admin, remote_ip: '10.0.0.1') }

  before do
    create(:account_user, account: other_account, user: user)
    client_id = user.create_new_auth_token['client']
    user.save!
    UserSession.create!(user: user, client_id: client_id)
    create(:notification_subscription, user: user)
    allow(ActionCable.server).to receive(:broadcast)
  end

  it 'revokes the login tokens and with them the sessions' do
    service.perform

    expect(user.reload.tokens).to eq({})
    expect(user.user_sessions).to be_empty
  end

  it 'stops push notifications' do
    service.perform

    expect(user.notification_subscriptions.reload).to be_empty
  end

  it 'rotates the pubsub token and signs out the open tabs of every account before closing their streams' do
    previous_pubsub_token = user.pubsub_token
    broadcasts = []
    allow(ActionCable.server).to receive(:broadcast) { |stream, payload| broadcasts << [stream, payload] }

    service.perform

    expect(user.reload.pubsub_token).not_to eq(previous_pubsub_token)
    [account, other_account].each do |member_account|
      logout = broadcasts.index([previous_pubsub_token, { event: 'user:logout', data: { account_id: member_account.id } }])
      close = broadcasts.index([RoomChannel.account_user_stream(member_account.id, user.id), { event: 'user:logout' }])
      expect(logout).to be < close
    end
  end

  it 'keeps the personal access token' do
    access_token = user.access_token.token

    service.perform

    expect(user.reload.access_token.token).to eq(access_token)
  end

  it 'logs who signed the user out' do
    allow(Rails.logger).to receive(:info)

    service.perform

    expect(Rails.logger).to have_received(:info).with(
      a_string_including('[SUPER_ADMIN_FORCE_LOGOUT]', 'scope=user', "actor_id=#{super_admin.id}", "user_id=#{user.id}", 'ip=10.0.0.1')
    )
  end
end
