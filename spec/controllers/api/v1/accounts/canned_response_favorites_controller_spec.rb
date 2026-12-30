require 'rails_helper'

RSpec.describe 'Canned Response Favorites API', type: :request do
  let(:account) { create(:account) }
  let(:agent) { create(:user, account: account, role: :agent) }
  let(:canned_response) { create(:canned_response, account: account) }
  let(:favorite_url) { "/api/v1/accounts/#{account.id}/canned_responses/#{canned_response.id}/favorite" }
  let(:agent_favorites) { agent.canned_response_favorites.where(canned_response: canned_response) }

  describe 'GET /api/v1/accounts/{account.id}/canned_response_favorites' do
    let(:favorites_url) { "/api/v1/accounts/#{account.id}/canned_response_favorites" }

    context 'when it is an unauthenticated user' do
      it 'returns unauthorized' do
        get favorites_url

        expect(response).to have_http_status(:unauthorized)
      end
    end

    context 'when it is an authenticated user' do
      let(:inbox_response) { create(:canned_response, :private, account: account) }

      before do
        create(:canned_response_scope, canned_response: inbox_response, user_ids: [agent.id], inbox_ids: [create(:inbox, account: account).id])
        create(:canned_response_favorite, account: account, user: agent, canned_response: canned_response)
        create(:canned_response_favorite, account: account, user: agent, canned_response: inbox_response)
        get favorites_url, headers: agent.create_new_auth_token, as: :json
      end

      it 'counts the favorites across inboxes' do
        expect(response.parsed_body).to eq('count' => 2, 'limit' => CannedResponseFavorite::LIMIT)
      end
    end
  end

  describe 'POST /api/v1/accounts/{account.id}/canned_responses/:id/favorite' do
    context 'when it is an unauthenticated user' do
      it 'returns unauthorized' do
        post favorite_url

        expect(response).to have_http_status(:unauthorized)
      end
    end

    context 'when it is an authenticated user' do
      let(:favorite) { post favorite_url, headers: agent.create_new_auth_token, as: :json }

      it 'favorites the response' do
        expect { favorite }.to change(agent_favorites, :count).from(0).to(1)
      end

      it 'returns the new favorites count' do
        favorite

        expect(response.parsed_body).to eq('count' => 1, 'limit' => CannedResponseFavorite::LIMIT)
      end

      context 'when the response is already a favorite' do
        before { create(:canned_response_favorite, account: account, user: agent, canned_response: canned_response) }

        it 'keeps a single favorite' do
          expect { favorite }.not_to change(agent_favorites, :count)
        end
      end

      context 'when the response is personal to the agent' do
        let(:canned_response) { create(:canned_response, :private, account: account) }

        before { create(:canned_response_scope, canned_response: canned_response, user_ids: [agent.id]) }

        it 'favorites the response' do
          expect { favorite }.to change(agent_favorites, :count).from(0).to(1)
        end
      end

      context 'when the response is personal to someone else' do
        let(:canned_response) { create(:canned_response, :private, account: account) }

        it 'returns not found' do
          favorite

          expect(response).to have_http_status(:not_found)
        end
      end

      context 'when the response is from another account' do
        let(:canned_response) { create(:canned_response) }

        it 'returns not found' do
          favorite

          expect(response).to have_http_status(:not_found)
        end
      end

      context 'when the agent reached the limit' do
        before do
          create_list(:canned_response, CannedResponseFavorite::LIMIT, account: account).each do |response|
            create(:canned_response_favorite, account: account, user: agent, canned_response: response)
          end
        end

        it 'returns unprocessable entity' do
          favorite

          expect(response).to have_http_status(:unprocessable_entity)
        end
      end
    end
  end

  describe 'DELETE /api/v1/accounts/{account.id}/canned_responses/:id/favorite' do
    context 'when it is an unauthenticated user' do
      it 'returns unauthorized' do
        delete favorite_url

        expect(response).to have_http_status(:unauthorized)
      end
    end

    context 'when it is an authenticated user' do
      let(:unfavorite) { delete favorite_url, headers: agent.create_new_auth_token, as: :json }

      context 'when the response is a favorite' do
        before { create(:canned_response_favorite, account: account, user: agent, canned_response: canned_response) }

        it 'removes the favorite' do
          expect { unfavorite }.to change(agent_favorites, :count).from(1).to(0)
        end

        it 'returns the new favorites count' do
          unfavorite

          expect(response.parsed_body).to eq('count' => 0, 'limit' => CannedResponseFavorite::LIMIT)
        end
      end

      context 'when another agent favorited the response' do
        before do
          create(:canned_response_favorite, account: account, user: create(:user, account: account), canned_response: canned_response)
        end

        it 'keeps their favorite' do
          expect { unfavorite }.not_to change(CannedResponseFavorite, :count)
        end
      end

      context 'when the response is not a favorite' do
        it 'returns ok' do
          unfavorite

          expect(response).to have_http_status(:ok)
        end
      end
    end
  end
end
