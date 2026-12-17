require 'rails_helper'

RSpec.describe 'Super Admin force logout', type: :request do
  let(:super_admin) { create(:super_admin) }
  let(:account) { create(:account) }
  let(:user) { create(:user, account: account, role: :agent) }

  before do
    user.create_new_auth_token
    user.save!
    allow(ActionCable.server).to receive(:broadcast)
  end

  describe 'POST /super_admin/users/:user_id/force_logout' do
    it 'requires a signed in super admin' do
      post "/super_admin/users/#{user.id}/force_logout"

      expect(response).to have_http_status(:redirect)
      expect(user.reload.tokens).not_to eq({})
    end

    it 'signs the user out of all sessions' do
      sign_in(super_admin, scope: :super_admin)

      post "/super_admin/users/#{user.id}/force_logout"

      expect(response).to redirect_to("/super_admin/users/#{user.id}")
      expect(user.reload.tokens).to eq({})
    end
  end

  describe 'POST /super_admin/accounts/:account_id/force_logout' do
    it 'requires a signed in super admin' do
      expect do
        post "/super_admin/accounts/#{account.id}/force_logout"
      end.not_to have_enqueued_job(Users::ForceLogoutAccountJob)
    end

    it 'signs out the users of the account in the background' do
      sign_in(super_admin, scope: :super_admin)

      expect do
        post "/super_admin/accounts/#{account.id}/force_logout"
      end.to have_enqueued_job(Users::ForceLogoutAccountJob).with(account, super_admin, anything)
      expect(response).to redirect_to("/super_admin/accounts/#{account.id}")
    end
  end
end
