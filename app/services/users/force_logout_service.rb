# Signs a user out of every browser and mobile app session for a super admin.
# Login tokens are the source of truth: without them the user cannot call the API, and
# User#sync_user_sessions drops the matching sessions. The websocket authenticates with the
# pubsub token, so that is rotated and the open connections are closed as well.
# Personal access tokens (API keys used by scripts and integrations) are left untouched.
class Users::ForceLogoutService
  pattr_initialize [:user!, :actor!, { remote_ip: nil, account: nil }]

  def perform
    previous_pubsub_token = user.pubsub_token
    revoke_sessions
    disconnect(previous_pubsub_token)
    log
  end

  private

  def revoke_sessions
    User.transaction do
      user.update!(tokens: {}, pubsub_token: User.generate_unique_secure_token)
      user.notification_subscriptions.destroy_all
    end
  end

  # The open dashboard signs itself out on user:logout; closing the account streams cuts off
  # a tab that ignores it, and its reconnect is refused because the pubsub token has changed
  def disconnect(previous_pubsub_token)
    user.account_ids.each do |account_id|
      ActionCable.server.broadcast(previous_pubsub_token, { event: 'user:logout', data: { account_id: account_id } })
      ActionCable.server.broadcast(RoomChannel.account_user_stream(account_id, user.id), { event: 'user:logout' })
    end
  end

  def log
    fields = {
      scope: account ? 'account' : 'user',
      actor_id: actor.id,
      actor_email: actor.email,
      user_id: user.id,
      user_email: user.email,
      account_id: account&.id,
      account_ids: user.account_ids.join(','),
      ip: remote_ip
    }.compact
    Rails.logger.info("[SUPER_ADMIN_FORCE_LOGOUT] #{fields.map { |key, value| "#{key}=#{value}" }.join(' ')}")
  end
end

Users::ForceLogoutService.prepend_mod_with('Users::ForceLogoutService')
