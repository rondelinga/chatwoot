require 'rails_helper'

RSpec.describe Mia::WorkflowEvents::DeliverJob do
  let(:payload) do
    {
      'event' => 'conversation_created',
      'event_id' => 'cw-conversation_created-1-1',
      'occurred_at' => '2026-12-02T14:14:57.123Z',
      'data' => {
        'conversation_id' => 1,
        'status' => 'open',
        'assignee_id' => nil,
        'inbox_id' => 2,
        'changed_at' => '2026-12-02T14:14:57.123Z'
      }
    }
  end

  around do |example|
    with_modified_env(
      MIA_WORKFLOW_EVENTS_WEBHOOK_URL: 'https://example.test/hook',
      MIA_WORKFLOW_EVENTS_WEBHOOK_SECRET: 'c' * 64,
      MIA_WORKFLOW_EVENTS_ACCOUNT_ID: '1'
    ) { example.run }
  end

  it 'delivers through the client when configured' do
    expect(Mia::WorkflowEvents::Client).to receive(:deliver).with(payload)
    described_class.perform_now(payload)
  end

  it 'does nothing when the webhook is not configured' do
    with_modified_env MIA_WORKFLOW_EVENTS_WEBHOOK_URL: nil,
                      MIA_WORKFLOW_EVENTS_WEBHOOK_SECRET: nil,
                      MIA_WORKFLOW_EVENTS_ACCOUNT_ID: nil do
      expect(Mia::WorkflowEvents::Client).not_to receive(:deliver)
      described_class.perform_now(payload)
    end
  end
end
