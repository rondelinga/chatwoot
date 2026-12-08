require 'rails_helper'

RSpec.describe Users::ForceLogoutService do
  let(:account) { create(:account) }
  let(:other_account) { create(:account) }
  let(:user) { create(:user, account: account, role: :agent) }
  let(:super_admin) { create(:super_admin) }

  before do
    create(:account_user, account: other_account, user: user)
    allow(ActionCable.server).to receive(:broadcast)
  end

  it 'records the forced logout in the audit log of every account of the user' do
    described_class.new(user: user, actor: super_admin, remote_ip: '10.0.0.1').perform

    logs = Enterprise::AuditLog.where(auditable: user, action: 'force_logout')
    expect(logs.pluck(:associated_id)).to contain_exactly(account.id, other_account.id)
    expect(logs.first).to have_attributes(user_id: user.id, username: super_admin.email, remote_address: '10.0.0.1')
  end
end
