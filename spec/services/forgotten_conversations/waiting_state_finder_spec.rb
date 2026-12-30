require 'rails_helper'

RSpec.describe ForgottenConversations::WaitingStateFinder do
  subject(:state) { described_class.new(account: account, conversations: [conversation.reload]).perform.first }

  let(:now) { Time.zone.parse('2026-12-30 12:00:00 UTC') } # Wednesday
  let(:account) { create(:account) }
  let(:agent) { create(:user, account: account, role: :agent) }
  let(:inbox) { create(:inbox, account: account) }
  let(:conversation) { travel_to(now - 1.hour) { create(:conversation, account: account, inbox: inbox, assignee: agent) } }

  before { travel_to(now) }

  def write_message(minutes_ago, **attributes)
    travel_to(now - minutes_ago.minutes)
    create(:message, account: account, inbox: inbox, conversation: conversation, **attributes)
    travel_to(now)
  end

  def reply(minutes_ago, **attributes)
    write_message(minutes_ago, message_type: :outgoing, sender: agent, **attributes)
  end

  context 'when nobody has written yet' do
    it { is_expected.to be_nil }
  end

  it 'does not take a campaign for a reply of the agent' do
    reply(20, additional_attributes: { 'campaign_id' => 1 })
    expect(state).to be_nil
  end

  it 'does not take a forwarded email for a reply to the customer' do
    reply(20, content_attributes: { 'forwarded_message_id' => 1 })
    expect(state).to be_nil
  end

  it 'returns the state of every chat' do
    write_message(20, message_type: :incoming)
    other = create(:conversation, account: account, inbox: inbox, assignee: agent)
    create(:message, account: account, inbox: inbox, conversation: other, message_type: :outgoing, sender: agent)
    states = described_class.new(account: account, conversations: [conversation.reload, other.reload]).perform

    expect(states.map(&:reason)).to eq(%w[awaiting_reply customer_silent])
  end

  context 'when the customer waits for a reply' do
    before do
      reply(40)
      write_message(20, message_type: :incoming)
    end

    it 'counts from the first unanswered message' do
      write_message(5, message_type: :incoming)

      expect(state).to have_attributes(reason: 'awaiting_reply', since: now - 20.minutes)
    end

    it 'ignores private notes and activities' do
      reply(10, private: true)
      write_message(5, message_type: :activity)

      expect(state).to have_attributes(reason: 'awaiting_reply', since: now - 20.minutes)
    end

    it 'starts over from a public reply' do
      reply(2)

      expect(state).to have_attributes(reason: 'customer_silent', since: now - 2.minutes)
    end

    it 'ignores snoozed chats' do
      conversation.update!(status: :snoozed)
      expect(state).to be_nil
    end

    it 'ignores resolved chats' do
      conversation.update!(status: :resolved)
      expect(state).to be_nil
    end

    it 'ignores unassigned chats' do
      conversation.update!(assignee: nil)
      expect(state).to be_nil
    end
  end

  it 'does not count the time a chat was closed as silence' do
    reply(50)
    conversation.update!(status: :resolved)
    conversation.update!(status: :open)

    expect(state).to have_attributes(reason: 'customer_silent', since: now)
  end

  it 'counts from the return of a snoozed chat' do
    write_message(50, message_type: :incoming)
    conversation.update!(status: :snoozed)
    travel_to(now + 10.minutes)
    conversation.update!(status: :open)

    expect(state).to have_attributes(reason: 'awaiting_reply', since: now + 10.minutes)
  end

  context 'with a Telegram inbox' do
    let(:inbox) { create(:channel_telegram, account: account).inbox }

    it 'tracks the chat' do
      write_message(20, message_type: :incoming)
      expect(state.reason).to eq('awaiting_reply')
    end
  end

  [:channel_email, :channel_api].each do |channel|
    context "with a #{channel} inbox" do
      let(:inbox) { create(:inbox, account: account, channel: create(channel, account: account)) }

      it 'ignores a customer who waits for a reply' do
        write_message(20, message_type: :incoming)
        expect(state).to be_nil
      end

      it 'ignores a silent customer' do
        reply(20)
        expect(state).to be_nil
      end
    end
  end

  context 'with working hours' do
    let(:today) { inbox.working_hours.find_by(day_of_week: now.wday) }

    before do
      write_message(30, message_type: :incoming)
      inbox.update!(working_hours_enabled: true, timezone: 'UTC')
    end

    it 'ignores chats outside working hours' do
      today.update!(open_hour: 13, close_hour: 17)
      expect(state).to be_nil
    end

    it 'counts from the opening time' do
      today.update!(open_hour: 11, open_minutes: 50, close_hour: 17)
      expect(state.since).to eq(now - 10.minutes)
    end

    it 'does not count the closed weekend when the inbox is open around the clock on weekdays' do
      sunday = Time.zone.parse('2026-12-27 10:00:00 UTC')
      inbox.working_hours.each do |day|
        weekend = [0, 6].include?(day.day_of_week)
        day.update!(closed_all_day: weekend, open_all_day: !weekend)
      end
      conversation.update_columns(waiting_since: sunday, status_changed_at: sunday) # rubocop:disable Rails/SkipsModelValidations

      expect(state.since).to eq(Time.zone.parse('2026-12-28 00:00:00 UTC'))
    end

    it 'does not restart at midnight when the inbox is always open' do
      inbox.working_hours.each { |day| day.update!(closed_all_day: false, open_all_day: true) }
      conversation.update_columns(waiting_since: now - 13.hours, status_changed_at: now - 13.hours) # rubocop:disable Rails/SkipsModelValidations

      expect(state.since).to eq(now - 13.hours)
    end
  end
end
