require 'rails_helper'

RSpec.describe 'Forgotten chats API', type: :request do
  let(:account) { create(:account) }
  let(:admin) { create(:user, account: account, role: :administrator) }
  let(:agent) { create(:user, account: account, role: :agent) }
  let(:url) { "/api/v1/accounts/#{account.id}/forgotten_chats" }

  def update_settings(user, settings)
    patch url, headers: user.create_new_auth_token, params: settings, as: :json
  end

  it 'requires authentication' do
    get url
    expect(response).to have_http_status(:unauthorized)
  end

  it 'returns the default settings' do
    get url, headers: agent.create_new_auth_token

    expect(response.parsed_body['settings']).to include('enabled' => false, 'warning_after' => 3, 'critical_after' => 7,
                                                        'repeat_interval' => 2, 'max_notifications' => 3)
  end

  it "returns only the current agent's waiting chats" do
    account.update!(forgotten_chats: { 'enabled' => true })
    mine, other = [agent, admin].map do |assignee|
      conversation = create(:conversation, account: account, assignee: assignee)
      create(:message, account: account, inbox: conversation.inbox, conversation: conversation, message_type: :incoming)
      conversation
    end
    get url, headers: agent.create_new_auth_token

    ids = response.parsed_body['conversations'].pluck('id')
    expect(ids).to include(mine.display_id)
    expect(ids).not_to include(other.display_id)
  end

  it 'lets an administrator change the settings' do
    update_settings(admin, enabled: true, warning_after: 5)

    expect(response).to have_http_status(:ok)
    expect(account.reload.forgotten_chats_settings).to include('enabled' => true, 'warning_after' => 5, 'critical_after' => 7)
  end

  it 'does not let an agent change the settings' do
    update_settings(agent, enabled: true)

    expect(response).to have_http_status(:unauthorized)
    expect(account.reload.forgotten_chats_settings['enabled']).to be(false)
  end

  it 'rejects invalid settings' do
    [{ warning_after: 7 }, { warning_after: 0 }, { max_notifications: '3' }, { warning_color: 'red' }].each do |settings|
      update_settings(admin, settings)
      expect(response).to have_http_status(:unprocessable_entity)
    end
  end
end
