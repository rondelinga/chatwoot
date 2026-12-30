require 'rails_helper'

RSpec.describe Channel::Email do
  subject(:channel) { create(:channel_email, email: 'carlos@example.com', verified_for_sending: true) }

  describe '#valid?' do
    context 'when the email changes to a valid address' do
      before { channel.email = 'maria@example.com' }

      it { is_expected.to be_valid }
    end

    context 'when the email changes to an invalid address' do
      before { channel.email = 'maria at example.com' }

      it { is_expected.not_to be_valid }
    end

    context 'when another inbox uses the address in another case' do
      before do
        create(:channel_email, email: 'support@example.com')
        channel.email = 'Support@Example.com'
      end

      it { is_expected.not_to be_valid }
    end

    context 'with a stored invalid address' do
      before do
        channel.email = 'legacy-address'
        channel.save!(validate: false)
        channel.imap_port = 993
      end

      it { is_expected.to be_valid }
    end

    context 'with a stored address taken in another case' do
      before do
        create(:channel_email, email: 'support@example.com')
        channel.email = 'SUPPORT@example.com'
        channel.save!(validate: false)
        channel.imap_port = 993
      end

      it { is_expected.to be_valid }
    end
  end

  describe '#save!' do
    context 'when the email changes' do
      before { channel.update!(email: 'maria@example.com') }

      it 'remembers the former address' do
        expect(channel.previous_emails).to eq(['carlos@example.com'])
      end

      it 'keeps the sending verification' do
        expect(channel.verified_for_sending).to be(true)
      end
    end

    context 'when the email changes back to a former address' do
      before do
        channel.update!(email: 'maria@example.com')
        channel.update!(email: 'carlos@example.com')
      end

      it 'keeps only the other former address' do
        expect(channel.previous_emails).to eq(['maria@example.com'])
      end
    end

    context 'when only the letter case changes' do
      before { channel.update!(email: 'Carlos@example.com') }

      it 'does not remember the former spelling' do
        expect(channel.previous_emails).to be_empty
      end
    end
  end
end
