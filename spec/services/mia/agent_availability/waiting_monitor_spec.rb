require 'rails_helper'

RSpec.describe Mia::AgentAvailability::WaitingMonitor do
  let(:account) { create(:account) }
  let(:inbox) { create(:inbox, account: account) }
  let(:contact) { create(:contact, account: account, custom_attributes: { 'user_id' => 1_234_567 }) }
  let(:heartbeat) { { 'event_id' => 'hb-1', 'account_id' => account.id } }
  let!(:conversation) { create(:conversation, account: account, inbox: inbox, contact: contact, status: :open) }

  before { conversation.update!(waiting_since: Time.utc(2026, 12, 22, 14, 41, 10), assignee: nil) }

  it 'sends the player number of the contact as a string' do
    expect(described_class.payload(heartbeat, [inbox.id])['conversations']).to eq(
      [{
        'conversation_id' => conversation.display_id,
        'inbox_id' => inbox.id,
        'waiting_since' => '2026-12-22T14:41:10Z',
        'assignee_id' => nil,
        'player_id' => '1234567'
      }]
    )
  end

  it 'sends null when the contact has no player number' do
    contact.update!(custom_attributes: { 'user_id' => ' ' })

    expect(described_class.payload(heartbeat, [inbox.id])['conversations'].first).to include('player_id' => nil)
  end
end
