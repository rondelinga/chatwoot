require 'rails_helper'

RSpec.describe Mia::WorkflowEvents::DeliverMessageJob do
  include ActiveJob::TestHelper

  let(:url) { 'https://chat.mia.best/hook' }
  let(:payload) { { 'event' => 'message_created', 'event_id' => 'message_created-1', 'data' => { 'text' => 'private words' } } }

  around do |example|
    with_modified_env(
      MIA_WORKFLOW_EVENTS_WEBHOOK_URL: url,
      MIA_WORKFLOW_EVENTS_WEBHOOK_SECRET: 'c' * 64,
      MIA_WORKFLOW_EVENTS_ACCOUNT_ID: '1'
    ) { example.run }
  end

  before do
    allow(Resolv).to receive(:getaddresses).and_call_original
    allow(Resolv).to receive(:getaddresses).with('chat.mia.best').and_return(['1.2.3.4'])
  end

  [401, 429, 500, 503].each do |status|
    it "retries a #{status} with the same payload" do
      stub_request(:post, url).to_return(status: status)

      expect { described_class.perform_now(payload) }.to have_enqueued_job(described_class).with(payload)
    end
  end

  it 'retries a timeout' do
    stub_request(:post, url).to_timeout

    expect { described_class.perform_now(payload) }.to have_enqueued_job(described_class).with(payload)
  end

  it 'gives up after six attempts without raising' do
    stub_request(:post, url).to_return(status: 503)
    allow(Rails.logger).to receive(:error)

    perform_enqueued_jobs { described_class.perform_later(payload) }

    expect(WebMock).to have_requested(:post, url).times(6)
    expect(Rails.logger).to have_received(:error).with('[Mia::WorkflowEvents] giving up on message_created-1: 503 code=none')
  end

  it 'drops a 400 and logs the code from the response without the text' do
    stub_request(:post, url).to_return(status: 400, body: '{"code":"INVALID"}')
    allow(Rails.logger).to receive(:warn)

    expect { described_class.perform_now(payload) }.not_to have_enqueued_job(described_class)
    expect(Rails.logger).to have_received(:warn).with('[Mia::WorkflowEvents] dropping message_created-1: 400 code=INVALID')
  end

  it 'sends nothing when the webhook is not configured' do
    with_modified_env MIA_WORKFLOW_EVENTS_WEBHOOK_URL: nil do
      described_class.perform_now(payload)
    end

    expect(WebMock).not_to have_requested(:post, url)
  end
end
