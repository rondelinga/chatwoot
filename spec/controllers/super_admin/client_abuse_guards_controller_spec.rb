require 'rails_helper'

RSpec.describe 'Super Admin client abuse guard', type: :request do
  let(:super_admin) { create(:super_admin) }
  let(:account) { create(:account) }

  describe 'PATCH /super_admin/accounts/:account_id/client_abuse_guard' do
    it 'requires a signed in super admin' do
      patch "/super_admin/accounts/#{account.id}/client_abuse_guard", params: { enabled: '1' }

      expect(response).to have_http_status(:redirect)
      expect(account.reload.client_abuse_guard_enabled?).to be(false)
    end

    it 'turns the guard on and off for the account' do
      sign_in(super_admin, scope: :super_admin)

      patch "/super_admin/accounts/#{account.id}/client_abuse_guard", params: { enabled: '1' }

      expect(response).to redirect_to("/super_admin/accounts/#{account.id}")
      expect(account.reload.client_abuse_guard_enabled?).to be(true)

      patch "/super_admin/accounts/#{account.id}/client_abuse_guard", params: { enabled: '0' }

      expect(account.reload.client_abuse_guard_enabled?).to be(false)
    end
  end
end
