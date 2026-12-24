require 'rails_helper'

RSpec.describe Mia::WorkflowEvents::Emitter do
  include ActiveJob::TestHelper

  let!(:account) { create(:account) }
  let!(:inbox) { create(:inbox, account: account) }
  let!(:agent) { create(:user, account: account, role: :agent) }
  let!(:conversation) { create(:conversation, account: account, inbox: inbox, assignee: agent, status: :open) }
  let(:occurred_at) { Time.utc(2026, 12, 2, 14, 14, 57, 123_000) }

  around do |example|
    with_modified_env(
      MIA_WORKFLOW_EVENTS_WEBHOOK_URL: 'https://example.test/hook',
      MIA_WORKFLOW_EVENTS_WEBHOOK_SECRET: 'b' * 64,
      MIA_WORKFLOW_EVENTS_ACCOUNT_ID: account.id.to_s
    ) { example.run }
  end

  it 'enqueues a compact conversation_created payload' do
    expect do
      described_class.conversation_created(conversation, occurred_at: occurred_at)
    end.to have_enqueued_job(Mia::WorkflowEvents::DeliverJob).with(
      {
        'event' => 'conversation_created',
        'event_id' => described_class.event_id('conversation_created', conversation, occurred_at),
        'occurred_at' => '2026-12-02T14:14:57.123Z',
        'data' => {
          'conversation_id' => conversation.display_id,
          'status' => 'open',
          'assignee_id' => agent.id,
          'inbox_id' => inbox.id,
          'changed_at' => '2026-12-02T14:14:57.123Z'
        }
      }
    )
  end

  it 'enqueues conversation_status_changed' do
    conversation.update!(status: :resolved)

    expect do
      described_class.conversation_status_changed(conversation, occurred_at: occurred_at)
    end.to have_enqueued_job(Mia::WorkflowEvents::DeliverJob).with(
      hash_including(
        'event' => 'conversation_status_changed',
        'data' => hash_including(
          'conversation_id' => conversation.display_id,
          'status' => 'resolved',
          'assignee_id' => agent.id
        )
      )
    )
  end

  it 'skips statuses that MIA does not accept' do
    conversation.update!(status: :queued)

    expect do
      described_class.conversation_status_changed(conversation, occurred_at: occurred_at)
    end.not_to have_enqueued_job(Mia::WorkflowEvents::DeliverJob)
  end

  it 'does nothing when the webhook is not configured for the account' do
    with_modified_env MIA_WORKFLOW_EVENTS_ACCOUNT_ID: '0' do
      expect do
        described_class.conversation_created(conversation, occurred_at: occurred_at)
      end.not_to have_enqueued_job(Mia::WorkflowEvents::DeliverJob)
    end
  end
end
