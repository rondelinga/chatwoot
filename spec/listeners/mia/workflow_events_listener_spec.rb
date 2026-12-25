require 'rails_helper'

RSpec.describe Mia::WorkflowEventsListener do
  let(:listener) { described_class.instance }
  let!(:account) { create(:account) }
  let!(:inbox) { create(:inbox, account: account) }
  let!(:agent) { create(:user, account: account, role: :agent) }
  let!(:conversation) { create(:conversation, account: account, inbox: inbox, assignee: agent, status: :open) }
  let(:timestamp) { Time.utc(2026, 12, 2, 14, 14, 57, 123_000) }

  around do |example|
    with_modified_env(
      MIA_WORKFLOW_EVENTS_WEBHOOK_URL: 'https://example.test/hook',
      MIA_WORKFLOW_EVENTS_WEBHOOK_SECRET: 'b' * 64,
      MIA_WORKFLOW_EVENTS_ACCOUNT_ID: account.id.to_s
    ) { example.run }
  end

  it 'forwards conversation.created' do
    event = Events::Base.new('conversation.created', timestamp, conversation: conversation)
    expect(Mia::WorkflowEvents::Emitter).to receive(:conversation_created).with(conversation, occurred_at: timestamp)
    listener.conversation_created(event)
  end

  it 'forwards conversation.status_changed' do
    event = Events::Base.new('conversation.status_changed', timestamp, conversation: conversation)
    expect(Mia::WorkflowEvents::Emitter).to receive(:conversation_status_changed).with(conversation, occurred_at: timestamp)
    listener.conversation_status_changed(event)
  end

  it 'forwards assignee.changed when assignee_id changed' do
    event = Events::Base.new(
      'assignee.changed',
      timestamp,
      conversation: conversation,
      changed_attributes: { 'assignee_id' => [nil, agent.id] }
    )
    expect(Mia::WorkflowEvents::Emitter).to receive(:conversation_assignee_changed).with(conversation, occurred_at: timestamp)
    listener.assignee_changed(event)
  end

  it 'ignores assignee.changed that only touches bot assignment' do
    event = Events::Base.new(
      'assignee.changed',
      timestamp,
      conversation: conversation,
      changed_attributes: { 'assignee_agent_bot_id' => [nil, 9] }
    )
    expect(Mia::WorkflowEvents::Emitter).not_to receive(:conversation_assignee_changed)
    listener.assignee_changed(event)
  end

  it 'forwards message.created' do
    message = create(:message, account: account, inbox: inbox, conversation: conversation)
    event = Events::Base.new('message.created', timestamp, message: message)
    expect(Mia::WorkflowEvents::MessageEmitter).to receive(:message_created).with(message)
    listener.message_created(event)
  end
end
