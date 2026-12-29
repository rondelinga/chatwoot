module AgentActivity::OnlineStatusTrackerHook
  def last_seen_at(account_id, user_id)
    connected_time = ::Redis::Alfred.zscore(presence_key(account_id, 'User'), user_id)
    Time.zone.at(connected_time) if connected_time
  end

  def update_presence(account_id, obj_type, obj_id)
    track_agent_return(account_id, obj_id) if obj_type == 'User'
    super
  end

  private

  def track_agent_return(account_id, user_id)
    last_seen = last_seen_at(account_id, user_id)
    return if last_seen.present? && last_seen > AgentActivityLog::ABSENCE_LIMIT.ago

    status = get_status(account_id, user_id)
    AgentActivity::ActivityTracker.track_return(account_id, user_id, status) if status
  rescue StandardError => e
    Rails.logger.error("Failed to track agent return: #{e.message}")
  end
end
