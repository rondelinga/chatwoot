require 'rails_helper'

RSpec.describe 'Label API with pinned labels', type: :request do
  let(:account) { create(:account) }
  let(:label) { create(:label, account: account) }
  let(:admin) { create(:user, account: account, role: :administrator) }
  let(:agent) { create(:user, account: account, role: :agent) }

  describe 'DELETE /api/v1/accounts/{account.id}/labels/:id' do
    subject(:delete_label) do
      delete "/api/v1/accounts/#{account.id}/labels/#{label.id}", headers: admin.create_new_auth_token, as: :json
    end

    context 'when an agent pinned the label' do
      before { agent.pin_label(label) }

      it 'responds with ok' do
        delete_label

        expect(response).to have_http_status(:ok)
      end

      it 'deletes the label' do
        expect { delete_label }.to change(Label, :count).by(-1)
      end

      it 'removes the pin' do
        expect { delete_label }.to change(UserPinnedLabel, :count).from(1).to(0)
      end
    end
  end
end
