require 'rails_helper'

RSpec.describe ClientAbuseGuard do
  def enable_guard(account)
    account.update_client_abuse_guard!(true)
  end

  def browser_for(browser_name:, browser_version:, platform_name:, platform_version:)
    {
      'browser_name' => browser_name,
      'browser_version' => browser_version,
      'platform_name' => platform_name,
      'platform_version' => platform_version
    }
  end

  describe 'client identifier' do
    it 'blocks the contact and resolves open chats when the identifier is not numeric' do
      conversation = create(:conversation)
      another = create(:conversation, account: conversation.account, contact: conversation.contact, inbox: conversation.inbox)
      enable_guard(conversation.account)

      conversation.contact.update!(identifier: 'IT department')

      expect(conversation.contact.reload).to be_blocked
      expect(conversation.contact.blocked_until).to be_nil
      expect(conversation.reload).to be_resolved
      expect(another.reload).to be_resolved
    end

    it 'leaves a numeric client id and an empty identifier alone' do
      numeric = create(:conversation)
      blank = create(:conversation)
      enable_guard(numeric.account)
      enable_guard(blank.account)

      numeric.contact.update!(identifier: '104228')
      blank.contact.update!(identifier: '')

      expect(numeric.contact.reload).not_to be_blocked
      expect(numeric.reload).to be_open
      expect(blank.contact.reload).not_to be_blocked
      expect(blank.reload).to be_open
    end

    it 'blocks a new chat opened by a contact that already has a non-numeric identifier' do
      account = create(:account)
      enable_guard(account)
      contact = create(:contact, account: account, identifier: 'support')
      conversation = create(:conversation, account: account, contact: contact)

      expect(contact.reload).to be_blocked
      expect(conversation).to be_resolved
    end

    it 'does nothing when the account setting is off' do
      conversation = create(:conversation)
      conversation.contact.update!(identifier: 'IT department')

      expect(conversation.contact.reload).not_to be_blocked
      expect(conversation.reload).to be_open
    end
  end

  describe 'browser and OS masks' do
    let(:account) { create(:account) }
    let(:contact) { create(:contact, account: account) }

    before { enable_guard(account) }

    def open_chat_with(browser)
      create(
        :conversation,
        account: contact.account,
        contact: contact,
        additional_attributes: { browser: browser }
      )
    end

    it 'blocks Chrome 1248 on Generic Linux and an unrecognized browser on Unknown' do
      chrome = open_chat_with(
        browser_for(
          browser_name: 'Chrome', browser_version: '1248.0',
          platform_name: 'Generic Linux', platform_version: '0'
        )
      )
      expect(chrome).to be_resolved
      expect(contact.reload).to be_blocked

      contact.update!(blocked: false)
      unknown = open_chat_with(
        browser_for(
          browser_name: 'Unknown Browser', browser_version: '0.0',
          platform_name: 'Unknown', platform_version: '0'
        )
      )

      expect(unknown).to be_resolved
      expect(contact.reload).to be_blocked
    end

    it 'blocks Unknown Browser 0.0 on Generic Linux' do
      suspicious = described_class.suspicious_browser?(
        browser_for(
          browser_name: 'Unknown Browser', browser_version: '0.0',
          platform_name: 'Generic Linux', platform_version: '0'
        )
      )

      expect(suspicious).to be(true)
    end

    it 'blocks a Chrome build whose major version is 1248' do
      conversation = create(
        :conversation,
        account: contact.account,
        contact: contact,
        additional_attributes: {
          browser: {
            browser_name: 'Chrome',
            browser_version: '1248.0.1',
            platform_name: 'Windows',
            platform_version: '10'
          }
        }
      )

      expect(conversation).to be_resolved
      expect(contact.reload).to be_blocked
    end

    it 'blocks a real browser on Generic Linux 0' do
      chrome = open_chat_with(
        browser_for(
          browser_name: 'Chrome', browser_version: '124.0.0.0',
          platform_name: 'Generic Linux', platform_version: '0'
        )
      )

      expect(chrome).to be_resolved
      expect(contact.reload).to be_blocked
    end

    it 'does not block a real browser on Unknown 0 or Android' do
      unknown = open_chat_with(
        browser_for(
          browser_name: 'Chrome', browser_version: '131.0',
          platform_name: 'Unknown', platform_version: '0'
        )
      )
      android = open_chat_with(
        browser_for(
          browser_name: 'Chrome', browser_version: '124.0.0.0',
          platform_name: 'Android', platform_version: '13'
        )
      )

      expect(unknown).to be_open
      expect(android).to be_open
      expect(contact.reload).not_to be_blocked
    end

    it 'does not block Unknown Browser 0.0 on a recognized OS' do
      conversation = open_chat_with(
        browser_for(
          browser_name: 'Unknown Browser', browser_version: '0.0',
          platform_name: 'macOS', platform_version: '10.15.7'
        )
      )

      expect(conversation).to be_open
      expect(contact.reload).not_to be_blocked
    end
  end
end
