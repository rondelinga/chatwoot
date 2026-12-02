require 'rails_helper'

RSpec.describe 'Inbox Manual Member API', type: :request do
  let(:account) { create(:account) }
  let(:inbox) { create(:inbox, account: account) }
  let(:administrator) { create(:user, account: account, role: :administrator) }
  let(:agent) { create(:user, account: account, role: :agent) }

  describe 'POST /api/v1/accounts/{account.id}/inbox_manual_members' do
    it 'returns unauthorized for an agent' do
      post "/api/v1/accounts/#{account.id}/inbox_manual_members",
           headers: agent.create_new_auth_token,
           params: { inbox_id: inbox.id, user_ids: [agent.id] },
           as: :json

      expect(response).to have_http_status(:unauthorized)
    end

    it 'adds the agent as a manual collaborator' do
      post "/api/v1/accounts/#{account.id}/inbox_manual_members",
           headers: administrator.create_new_auth_token,
           params: { inbox_id: inbox.id, user_ids: [agent.id] },
           as: :json

      expect(response).to have_http_status(:success)
      expect(inbox.inbox_members.find_by!(user_id: agent.id).manual).to be(true)
    end
  end

  describe 'DELETE /api/v1/accounts/{account.id}/inbox_manual_members' do
    it 'returns unauthorized for an agent' do
      create(:inbox_member, :manual, inbox: inbox, user: agent)

      delete "/api/v1/accounts/#{account.id}/inbox_manual_members",
             headers: agent.create_new_auth_token,
             params: { inbox_id: inbox.id, user_ids: [agent.id] },
             as: :json

      expect(response).to have_http_status(:unauthorized)
    end

    it 'removes a manual collaborator' do
      create(:inbox_member, :manual, inbox: inbox, user: agent)

      delete "/api/v1/accounts/#{account.id}/inbox_manual_members",
             headers: administrator.create_new_auth_token,
             params: { inbox_id: inbox.id, user_ids: [agent.id] },
             as: :json

      expect(response).to have_http_status(:success)
      expect(inbox.inbox_members.where(user_id: agent.id)).to be_empty
    end
  end

  describe 'GET /api/v1/accounts/{account.id}/inbox_teams' do
    it 'returns the manual flag with inbox collaborators' do
      create(:inbox_member, :manual, inbox: inbox, user: agent)

      get "/api/v1/accounts/#{account.id}/inbox_teams",
          headers: administrator.create_new_auth_token,
          params: { inbox_id: inbox.id },
          as: :json

      collaborator = response.parsed_body.dig('payload', 'agents').find { |row| row['id'] == agent.id }
      expect(response).to have_http_status(:success)
      expect(collaborator['manual']).to be(true)
      expect(collaborator['urgent']).to be(false)
    end
  end
end
