require 'rails_helper'

RSpec.describe ForgottenConversations::RefreshAccountJob do
  let(:account) { create(:account) }
  let(:agent) { create(:user, account: account, role: :agent) }

  it 'runs when the settings change' do
    expect { account.update!(forgotten_chats: { 'enabled' => true }) }.to have_enqueued_job(described_class).with(account)
  end

  it 'does not run for other account changes' do
    expect { account.update!(name: 'New name') }.not_to have_enqueued_job(described_class)
  end

  it 'checks the open assigned chats' do
    account.update!(forgotten_chats: { 'enabled' => true })
    assigned = create(:conversation, account: account, assignee: agent)
    create(:conversation, account: account)
    create(:conversation, account: account, assignee: agent, status: :resolved)
    clear_enqueued_jobs
    described_class.perform_now(account)

    expect(ForgottenConversations::CheckJob).to have_been_enqueued.once.with(assigned)
  end
end
