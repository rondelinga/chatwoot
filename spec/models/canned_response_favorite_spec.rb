require 'rails_helper'

RSpec.describe CannedResponseFavorite do
  let(:account) { create(:account) }
  let(:agent) { create(:user, account: account, role: :agent) }

  describe 'validations' do
    subject(:favorite) { build(:canned_response_favorite, account: account, user: agent, canned_response: canned_response) }

    let(:canned_response) { create(:canned_response, account: account) }

    context 'with a shared response of the account' do
      it { is_expected.to be_valid }
    end

    context 'when the response is from another account' do
      let(:canned_response) { create(:canned_response) }

      it { is_expected.not_to be_valid }
    end

    context 'when the user already favorited the response' do
      before { create(:canned_response_favorite, account: account, user: agent, canned_response: canned_response) }

      it { is_expected.not_to be_valid }
    end

    context 'when the user reached the limit' do
      before do
        create_list(:canned_response, described_class::LIMIT, account: account).each do |response|
          create(:canned_response_favorite, account: account, user: agent, canned_response: response)
        end
      end

      it { is_expected.not_to be_valid }
    end

    context 'when the limit is taken by hidden responses' do
      before do
        create_list(:canned_response, described_class::LIMIT, :private, account: account).each do |response|
          create(:canned_response_favorite, account: account, user: agent, canned_response: response)
        end
      end

      it { is_expected.to be_valid }
    end

    context 'when the limit is reached in another account' do
      before do
        other_account = create(:account)
        create_list(:canned_response, described_class::LIMIT, account: other_account).each do |response|
          create(:canned_response_favorite, account: other_account, user: agent, canned_response: response)
        end
      end

      it { is_expected.to be_valid }
    end
  end

  context 'when the canned response is destroyed' do
    let!(:favorite) { create(:canned_response_favorite, account: account, user: agent) }

    it 'goes with it' do
      expect { favorite.canned_response.destroy! }.to change(described_class, :count).by(-1)
    end
  end

  describe '.count_for' do
    subject(:count) { described_class.count_for(agent, account) }

    let(:personal_response) { create(:canned_response, :private, account: account) }

    before { create(:canned_response_favorite, account: account, user: agent) }

    context 'with a favorite of the user' do
      it { is_expected.to eq(1) }
    end

    context 'with a favorite tied to another inbox' do
      before do
        create(:canned_response_scope, canned_response: personal_response, user_ids: [agent.id], inbox_ids: [create(:inbox, account: account).id])
        create(:canned_response_favorite, account: account, user: agent, canned_response: personal_response)
      end

      it { is_expected.to eq(2) }
    end

    context 'with a favorite the user can no longer use' do
      before { create(:canned_response_favorite, account: account, user: agent, canned_response: personal_response) }

      it { is_expected.to eq(1) }
    end

    context 'with favorites of other users and accounts' do
      before do
        create(:canned_response_favorite, account: account, user: create(:user, account: account))
        create(:canned_response_favorite, user: agent)
      end

      it { is_expected.to eq(1) }
    end
  end

  describe '.favorited_at_for' do
    subject(:favorited_at) { described_class.favorited_at_for(agent, account) }

    let!(:favorite) { create(:canned_response_favorite, account: account, user: agent) }

    context 'with a favorite of the user' do
      it { is_expected.to eq(favorite.canned_response_id => favorite.created_at) }
    end

    context 'with favorites of other users and accounts' do
      before do
        create(:canned_response_favorite, account: account, user: create(:user, account: account))
        create(:canned_response_favorite, user: agent)
      end

      it { is_expected.to eq(favorite.canned_response_id => favorite.created_at) }
    end
  end
end
