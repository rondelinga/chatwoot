require 'rails_helper'

RSpec.describe 'Canned Responses API favorites', type: :request do
  let(:account) { create(:account) }
  let(:agent) { create(:user, account: account, role: :agent) }
  let(:canned_response) { create(:canned_response, account: account) }

  describe 'GET /api/v1/accounts/{account.id}/canned_responses' do
    let(:other_response) { create(:canned_response, account: account) }
    let(:favorited_at) do
      get "/api/v1/accounts/#{account.id}/canned_responses", headers: agent.create_new_auth_token, as: :json
      response.parsed_body.to_h { |item| [item['id'], item['favorited_at']] }
    end

    before do
      create(:canned_response_favorite, account: account, user: agent, canned_response: canned_response)
      create(:canned_response_favorite, account: account, user: create(:user, account: account), canned_response: other_response)
    end

    it 'marks only the favorites of the agent' do
      expect(favorited_at).to include(canned_response.id => be_present, other_response.id => nil)
    end
  end

  describe 'PATCH /api/v1/accounts/{account.id}/canned_responses/:id' do
    context 'when the response is a favorite of the agent' do
      before { create(:canned_response_favorite, account: account, user: agent, canned_response: canned_response) }

      it 'keeps it marked as a favorite' do
        patch "/api/v1/accounts/#{account.id}/canned_responses/#{canned_response.id}",
              params: { short_code: 'B' },
              headers: agent.create_new_auth_token,
              as: :json

        expect(response.parsed_body['favorited_at']).to be_present
      end
    end
  end
end
