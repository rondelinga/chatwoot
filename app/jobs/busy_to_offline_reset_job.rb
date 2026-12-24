# Runs every minute and moves agents to 'offline' once they have been 'busy' longer than the timeout
# (in minutes) configured in the account settings.
class BusyToOfflineResetJob < ApplicationJob
  queue_as :scheduled_jobs

  # Jobs scheduled before the switch to a recurring check still arrive with arguments
  def perform(*)
    AccountUser.busy.includes(:account).find_each do |account_user|
      reset(account_user) if timed_out?(account_user)
    rescue StandardError => e
      # One agent that cannot be saved must not keep the others busy
      ChatwootExceptionTracker.new(e, account: account_user.account).capture_exception
    end
  end

  private

  def timed_out?(account_user)
    timeout_minutes = account_user.account.busy_to_offline_timeout.to_i
    return false unless timeout_minutes.positive?

    busy_since = AgentActivityLog.busy_since(account_user.account_id, account_user.user_id) || account_user.updated_at
    busy_since <= timeout_minutes.minutes.ago
  end

  def reset(account_user)
    account_user.with_lock do
      account_user.update!(availability: :offline) if account_user.busy?
    end
    Rails.logger.info("[BusyToOfflineResetJob] Reset user #{account_user.user_id} to offline in account #{account_user.account_id}")
  end
end
