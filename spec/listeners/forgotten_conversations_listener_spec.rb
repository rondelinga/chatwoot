require 'rails_helper'

RSpec.describe ForgottenConversationsListener do
  let(:account) { create(:account, forgotten_chats: { 'enabled' => true }) }
  let(:agent) { create(:user, account: account, role: :agent) }
  let(:conversation) { create(:conversation, account: account, assignee: agent) }
  let(:message) { create(:message, account: account, inbox: conversation.inbox, conversation: conversation, message_type: :incoming) }

  def publish_message(message)
    clear_enqueued_jobs
    described_class.instance.message_created(Events::Base.new('message.created', Time.zone.now, message: message.reload))
  end

  it 'is registered in the async dispatcher' do
    expect(AsyncDispatcher.new.listeners).to include(described_class.instance)
  end

  it 'schedules the check at the first threshold' do
    conversation.update!(waiting_since: nil)
    publish_message(message)

    expect(ForgottenConversations::CheckJob).to have_been_enqueued.with(conversation).at(message.created_at + 3.minutes)
  end

  it 'schedules the check for the first message of a new chat' do
    travel_to(2.seconds.ago) { conversation }
    publish_message(message)

    expect(ForgottenConversations::CheckJob).to have_been_enqueued.with(conversation)
  end

  it 'does not schedule another check for a repeated customer message' do
    message
    publish_message(create(:message, account: account, inbox: conversation.inbox, conversation: conversation, message_type: :incoming))

    expect(ForgottenConversations::CheckJob).not_to have_been_enqueued
  end

  it 'does not schedule a check for a reply of the agent' do
    publish_message(create(:message, account: account, inbox: conversation.inbox, conversation: conversation, message_type: :outgoing, sender: agent))

    expect(ForgottenConversations::CheckJob).not_to have_been_enqueued
  end

  it 'ignores private notes' do
    publish_message(create(:message, account: account, inbox: conversation.inbox, conversation: conversation,
                                     message_type: :outgoing, sender: agent, private: true))

    expect(ForgottenConversations::CheckJob).not_to have_been_enqueued
  end

  it 'checks a chat given to an agent' do
    clear_enqueued_jobs
    described_class.instance.assignee_changed(Events::Base.new('assignee.changed', Time.zone.now, conversation: conversation))

    expect(ForgottenConversations::CheckJob).to have_been_enqueued.with(conversation)
  end
end
