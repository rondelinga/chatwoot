require 'rails_helper'

RSpec.describe Mia::WorkflowEvents::MessageEmitter do
  let(:account) { create(:account) }
  let(:conversation) { create(:conversation, account: account, assignee: nil, status: :open) }
  let(:message) { create_message(content: 'Help me') }

  around do |example|
    with_modified_env(
      MIA_WORKFLOW_EVENTS_WEBHOOK_URL: 'https://example.test/hook',
      MIA_WORKFLOW_EVENTS_WEBHOOK_SECRET: 'b' * 64,
      MIA_WORKFLOW_EVENTS_ACCOUNT_ID: account.id.to_s
    ) { example.run }
  end

  def create_message(**attributes)
    create(:message, account: account, inbox: conversation.inbox, conversation: conversation,
                     message_type: :incoming, sender: conversation.contact, **attributes)
  end

  it 'enqueues the customer message in the agreed format' do
    message.update!(created_at: Time.utc(2026, 12, 25, 10))

    expect { described_class.message_created(message) }.to have_enqueued_job(Mia::WorkflowEvents::DeliverMessageJob).with(
      {
        'event' => 'message_created',
        'event_id' => "message_created-#{message.id}",
        'occurred_at' => '2026-12-25T10:00:00Z',
        'data' => {
          'message_id' => message.id,
          'conversation_id' => conversation.display_id,
          'inbox_id' => conversation.inbox_id,
          'status' => 'open',
          'assignee_id' => nil,
          'has_attachment' => false,
          'text' => 'Help me'
        }
      }
    )
  end

  it 'sends queued conversations' do
    message
    conversation.update!(status: :queued)

    expect(described_class.payload(message.reload)['data']['status']).to eq('queued')
  end

  it 'sends an empty text for an attachment without a caption' do
    message = create_message(content: nil)
    message.attachments.create!(account: account, file_type: :image, external_url: 'https://example.test/photo.png')

    expect(described_class.payload(message)['data']).to include('text' => '', 'has_attachment' => true)
  end

  it 'cuts the text at 2000 characters without splitting an emoji' do
    message.content = "#{'a' * 1999}😀tail"

    expect(described_class.payload(message)['data']['text']).to eq('a' * 1999)
  end

  it 'ignores agent replies, private notes and bot messages' do
    agent = create(:user, account: account)
    bot = create(:agent_bot, account: account)
    messages = [
      create_message(message_type: :outgoing, sender: agent),
      create_message(message_type: :outgoing, sender: agent, private: true),
      create_message(sender: bot)
    ]

    expect { messages.each { |message| described_class.message_created(message) } }
      .not_to have_enqueued_job(Mia::WorkflowEvents::DeliverMessageJob)
  end

  it 'does nothing when the webhook is not configured for the account' do
    message

    with_modified_env MIA_WORKFLOW_EVENTS_ACCOUNT_ID: '0' do
      expect { described_class.message_created(message) }.not_to have_enqueued_job(Mia::WorkflowEvents::DeliverMessageJob)
    end
  end
end
