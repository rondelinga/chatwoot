# Alerts the assignee once the chat passes the first threshold, then repeats the alert until the limit is reached.
# Every run works out the next step from the current state, so a check after a pause continues the alerts.
class ForgottenConversations::CheckJob < ApplicationJob
  ALERT_EVENT = 'conversation.forgotten'.freeze
  SCHEDULED_KEY = 'FORGOTTEN_CONVERSATION_CHECK::%<id>d::%<time>d'.freeze

  queue_as :default

  def perform(conversation)
    @conversation = conversation
    return unless settings['enabled']

    state = find_state
    state ? process(state) : check_after_opening
  end

  private

  def process(state)
    log = ForgottenConversations::AlertLog.new(episode: state.episode, limit: settings['max_notifications'])
    return if log.sent_at.size >= settings['max_notifications']

    due_at = next_alert_at(state, log.sent_at.last)
    return schedule(due_at) if due_at.future?

    now = Time.current
    return unless log.claim_next(now)

    alert(state, first: log.sent_at.empty?)
    schedule(now + settings['repeat_interval'].minutes)
  end

  def next_alert_at(state, last_alert_at)
    return state.since + settings['warning_after'].minutes if last_alert_at.nil?

    last_alert_at + settings['repeat_interval'].minutes
  end

  def find_state
    ForgottenConversations::WaitingStateFinder.new(account: @conversation.account, conversations: [@conversation]).perform.first
  end

  def check_after_opening
    office_hours = ForgottenConversations::OfficeHours.new(inbox: @conversation.inbox)
    return unless @conversation.open? && office_hours.closed?

    opening_at = office_hours.next_opening_at
    schedule(opening_at) if opening_at
  end

  # Many messages lead to the same next check, one job is enough for it
  def schedule(time)
    key = format(SCHEDULED_KEY, id: @conversation.id, time: time.to_i)
    return unless Redis::Alfred.set(key, 1, nx: true, ex: (time - Time.current).ceil)

    self.class.set(wait_until: time).perform_later(@conversation)
  end

  def alert(state, first:)
    ActionCableBroadcastJob.perform_later(
      [@conversation.assignee.pubsub_token],
      ALERT_EVENT,
      state.payload.merge(account_id: @conversation.account_id, contact_name: @conversation.contact&.name, first_alert: first)
    )
  end

  def settings
    @settings ||= @conversation.account.forgotten_chats_settings
  end
end
