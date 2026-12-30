# Remembers in Redis which alerts of a waiting episode were sent, so that any check can continue from the right one.
class ForgottenConversations::AlertLog
  ALERT_KEY = 'FORGOTTEN_CONVERSATION_ALERT::%<episode>s::%<number>d'.freeze
  EPISODE_TTL = 2.days

  pattr_initialize [:episode!, :limit!]

  def sent_at
    @sent_at ||= (0...limit).lazy.map { |number| Redis::Alfred.get(key(number)) }.take_while(&:present?).map { |time| Time.zone.at(time.to_i) }.to_a
  end

  # Several checks can run at once, only the one that claims the alert sends it
  def claim_next(time)
    Redis::Alfred.set(key(sent_at.size), time.to_i, nx: true, ex: EPISODE_TTL)
  end

  private

  def key(number)
    format(ALERT_KEY, episode: episode, number: number)
  end
end
