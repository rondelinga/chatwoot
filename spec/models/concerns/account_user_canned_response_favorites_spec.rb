require 'rails_helper'

RSpec.describe AccountUserCannedResponseFavorites do
  let(:account_user) { create(:account_user) }
  let(:user) { account_user.user }
  let!(:favorite_in_other_account) { create(:canned_response_favorite, user: user) }

  context 'when the user leaves the account' do
    before do
      create(:canned_response_favorite, account: account_user.account, user: user)
      account_user.destroy!
    end

    it 'removes only the favorites of that account' do
      expect(user.canned_response_favorites).to contain_exactly(favorite_in_other_account)
    end
  end
end
