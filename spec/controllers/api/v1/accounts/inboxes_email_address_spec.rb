require 'rails_helper'

RSpec.describe 'Inbox API email address', type: :request do
  let(:account) { create(:account) }
  let(:admin) { create(:user, account: account, role: :administrator) }
  let(:email_channel) { create(:channel_email, account: account, email: 'old-support@example.com') }
  let(:channel_params) { { email: new_email } }
  let(:new_email) { 'new-support@example.com' }

  describe 'PATCH /api/v1/accounts/{account.id}/inboxes/:id' do
    subject(:update_email) do
      patch "/api/v1/accounts/#{account.id}/inboxes/#{email_channel.inbox.id}",
            headers: admin.create_new_auth_token,
            params: { channel: channel_params },
            as: :json
    end

    context 'with a valid address' do
      it 'returns the new address' do
        update_email

        expect(response.parsed_body['email']).to eq('new-support@example.com')
      end

      it 'returns the former address' do
        update_email

        expect(response.parsed_body['previous_emails']).to eq(['old-support@example.com'])
      end

      it 'refreshes the inbox cache key' do
        email_channel
        travel 1.minute

        expect { update_email }.to(change { account.reload.cache_keys[:inbox] })
      end
    end

    context 'when the mailbox needs a new sign-in' do
      before { email_channel.prompt_reauthorization! }

      it 'keeps the sign-in error state' do
        update_email

        expect(email_channel.reload).to be_reauthorization_required
      end
    end

    context 'when the mailbox settings change with the address' do
      let(:channel_params) { { email: new_email, imap_port: 993 } }

      before { email_channel.prompt_reauthorization! }

      it 'clears the sign-in error state' do
        update_email

        expect(email_channel.reload).not_to be_reauthorization_required
      end
    end

    context 'with an invalid address' do
      let(:new_email) { 'not-an-email' }

      it 'responds with unprocessable entity' do
        update_email

        expect(response).to have_http_status(:unprocessable_entity)
      end

      it 'keeps the old address' do
        expect { update_email }.not_to(change { email_channel.reload.email })
      end
    end

    context 'when another inbox uses the address' do
      let(:new_email) { 'taken@example.com' }

      before { create(:channel_email, email: 'taken@example.com') }

      it 'responds with the validation error' do
        update_email

        expect(response.parsed_body['message']).to eq('Email has already been taken')
      end
    end
  end
end
