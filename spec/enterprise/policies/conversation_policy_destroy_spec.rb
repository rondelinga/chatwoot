require 'rails_helper'

RSpec.describe ConversationPolicy, type: :policy do
  subject { described_class }

  let(:account) { create(:account) }
  let(:user) { create(:user, account: account, role: :administrator) }
  let(:account_user) { user.account_users.find_by(account: account) }
  let(:context) { { user: user, account: account, account_user: account_user } }
  let(:conversation) { create(:conversation, account: account) }

  permissions :destroy? do
    it 'allows an administrator without a custom role' do
      expect(subject).to permit(context, conversation)
    end

    it 'denies an administrator who was given a custom role' do
      account_user.update!(custom_role: create(:custom_role, account: account, permissions: ['conversation_manage']))

      expect(subject).not_to permit(context, conversation)
    end
  end
end
