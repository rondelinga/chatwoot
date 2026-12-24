require 'rails_helper'

RSpec.describe 'Agents inbox assignments API', type: :request do
  let(:account) { create(:account) }
  let!(:admin) { create(:user, account: account, role: :administrator) }
  let!(:agent) { create(:user, account: account, role: :agent) }
  let(:other_agent) { create(:user, account: account, role: :agent) }

  describe 'PUT /api/v1/accounts/{account.id}/agents/:id' do
    it 'adds selected inboxes as manual memberships' do
      inbox = create(:inbox, account: account)

      put "/api/v1/accounts/#{account.id}/agents/#{other_agent.id}",
          params: { inbox_ids: [inbox.id] },
          headers: admin.create_new_auth_token,
          as: :json

      expect(response).to have_http_status(:success)
      expect(inbox.inbox_members.find_by!(user_id: other_agent.id).manual).to be(true)
    end

    it 'does not remove team-synced inbox memberships omitted from inbox_ids' do
      inbox = create(:inbox, account: account)
      team = create(:team, account: account)
      create(:team_member, team: team, user: other_agent)
      InboxTeam.create!(inbox: inbox, team: team)

      put "/api/v1/accounts/#{account.id}/agents/#{other_agent.id}",
          params: { inbox_ids: [] },
          headers: admin.create_new_auth_token,
          as: :json

      expect(response).to have_http_status(:success)
      member = inbox.inbox_members.find_by(user_id: other_agent.id)
      expect(member).to be_present
      expect(member.manual).to be(false)
    end

    it 'drops the inboxes of a removed team even though the form still lists them' do
      inbox = create(:inbox, account: account)
      team = create(:team, account: account)
      InboxTeam.create!(inbox: inbox, team: team)
      create(:team_member, team: team, user: other_agent)

      put "/api/v1/accounts/#{account.id}/agents/#{other_agent.id}",
          params: { team_ids: [], inbox_ids: [inbox.id] },
          headers: admin.create_new_auth_token,
          as: :json

      expect(response).to have_http_status(:success)
      expect(inbox.inbox_members.where(user_id: other_agent.id)).to be_empty
    end

    it 'removes a manual inbox membership omitted from inbox_ids' do
      inbox = create(:inbox, account: account)
      create(:inbox_member, :manual, inbox: inbox, user: other_agent)

      put "/api/v1/accounts/#{account.id}/agents/#{other_agent.id}",
          params: { inbox_ids: [] },
          headers: admin.create_new_auth_token,
          as: :json

      expect(response).to have_http_status(:success)
      expect(inbox.inbox_members.where(user_id: other_agent.id)).to be_empty
    end
  end

  describe 'GET /api/v1/accounts/{account.id}/agents/:id/inboxes' do
    it 'returns the agent inbox memberships for an administrator' do
      inbox = create(:inbox, account: account)
      create(:inbox, account: account)
      create(:inbox_member, :manual, inbox: inbox, user: agent)

      get "/api/v1/accounts/#{account.id}/agents/#{agent.id}/inboxes",
          headers: admin.create_new_auth_token,
          as: :json

      expect(response).to have_http_status(:success)
      expect(response.parsed_body['inboxes'].pluck('id')).to contain_exactly(inbox.id)
    end
  end
end
