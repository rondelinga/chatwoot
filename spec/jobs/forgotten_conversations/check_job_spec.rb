require 'rails_helper'

RSpec.describe ForgottenConversations::CheckJob do
  let(:now) { Time.zone.parse('2026-12-30 12:00:00 UTC') }
  let(:account) { create(:account, forgotten_chats: { 'enabled' => true, 'max_notifications' => 2 }) }
  let(:agent) { create(:user, account: account, role: :agent) }
  let(:conversation) { create(:conversation, account: account, assignee: agent) }

  before do
    travel_to(now - 3.minutes)
    create(:message, account: account, inbox: conversation.inbox, conversation: conversation, message_type: :incoming)
    conversation.reload
    move_to(now)
    clear_enqueued_jobs
  end

  # The agent keeps the dashboard open
  def move_to(time)
    travel_to(time)
    OnlineStatusTracker.update_presence(account.id, 'User', agent.id)
  end

  def alerts
    enqueued_jobs.select { |job| job['job_class'] == 'ActionCableBroadcastJob' && job['arguments'][1] == 'conversation.forgotten' }
  end

  def next_check
    enqueued_jobs.reverse.find { |job| job['job_class'] == described_class.name }
  end

  it 'alerts the assignee once the first threshold has passed' do
    described_class.perform_now(conversation)

    expect(alerts.first['arguments'][0]).to eq([agent.pubsub_token])
    expect(alerts.first['arguments'][2]).to include('id' => conversation.display_id, 'reason' => 'awaiting_reply', 'first_alert' => true)
  end

  it 'repeats after the interval and stops at the limit' do
    described_class.perform_now(conversation)
    expect(next_check['scheduled_at'].to_time).to eq(now + 2.minutes)

    3.times do |number|
      move_to(now + (2 * (number + 1)).minutes)
      described_class.perform_now(conversation)
    end

    expect(alerts.size).to eq(2)
    expect(alerts.last['arguments'][2]).to include('first_alert' => false)
  end

  it 'alerts again after the threshold when the chat returns from snooze' do
    described_class.perform_now(conversation)
    conversation.update!(status: :snoozed)
    move_to(now + 2.minutes)
    described_class.perform_now(conversation)
    expect(alerts.size).to eq(1)

    move_to(now + 5.minutes)
    conversation.update!(status: :open)
    described_class.perform_now(conversation)
    expect(alerts.size).to eq(1)

    move_to(now + 8.minutes)
    described_class.perform_now(conversation)
    expect(alerts.size).to eq(2)
  end

  it 'continues the alerts when the chat returns to the same agent' do
    create(:inbox_member, inbox: conversation.inbox, user: agent)
    described_class.perform_now(conversation)
    conversation.update!(assignee: nil)
    move_to(now + 5.minutes)
    described_class.perform_now(conversation)
    expect(alerts.size).to eq(1)

    conversation.update!(assignee: agent)
    described_class.perform_now(conversation)
    expect(alerts.size).to eq(2)
  end

  it 'keeps the alert until the agent opens the dashboard' do
    travel_to(now + 10.minutes)
    described_class.perform_now(conversation)
    expect(alerts).to be_empty
    expect(next_check['scheduled_at'].to_time).to eq(now + 11.minutes)

    move_to(now + 11.minutes)
    described_class.perform_now(conversation)
    expect(alerts.last['arguments'][2]).to include('first_alert' => true)
  end

  it 'alerts an agent whose background tab reports its presence once a minute' do
    travel_to(now + 1.minute)
    described_class.perform_now(conversation)

    expect(alerts.size).to eq(1)
  end

  it 'alerts once when several checks are scheduled' do
    2.times { described_class.perform_now(conversation) }

    expect(alerts.size).to eq(1)
    expect(enqueued_jobs.count { |job| job['job_class'] == described_class.name }).to eq(1)
  end

  it 'waits until the threshold when it was raised' do
    account.update!(forgotten_chats: { 'enabled' => true, 'warning_after' => 5, 'critical_after' => 7 })
    clear_enqueued_jobs
    described_class.perform_now(conversation.reload)

    expect(alerts).to be_empty
    expect(next_check['scheduled_at'].to_time).to eq(now + 2.minutes)
  end

  it 'does not alert about a silent customer' do
    create(:message, account: account, inbox: conversation.inbox, conversation: conversation, message_type: :outgoing, sender: agent)
    clear_enqueued_jobs
    move_to(now + 10.minutes)
    described_class.perform_now(conversation.reload)

    expect(enqueued_jobs).to be_empty
  end

  it 'drops the repeats of an answered message' do
    described_class.perform_now(conversation)
    create(:message, account: account, inbox: conversation.inbox, conversation: conversation, message_type: :outgoing, sender: agent)
    clear_enqueued_jobs
    move_to(now + 2.minutes)
    described_class.perform_now(conversation.reload)

    expect(alerts).to be_empty
  end

  it 'does nothing when the alerts are disabled' do
    account.update!(forgotten_chats: { 'enabled' => false })
    clear_enqueued_jobs
    described_class.perform_now(conversation.reload)

    expect(enqueued_jobs).to be_empty
  end

  it 'checks again at the next opening outside working hours' do
    conversation.inbox.update!(working_hours_enabled: true, timezone: 'UTC')
    conversation.inbox.working_hours.find_by(day_of_week: now.wday).update!(open_hour: 9, close_hour: 11)
    clear_enqueued_jobs
    described_class.perform_now(conversation.reload)

    expect(alerts).to be_empty
    expect(next_check['scheduled_at'].to_time).to eq(Time.zone.parse('2026-12-31 09:00:00 UTC'))
  end
end
