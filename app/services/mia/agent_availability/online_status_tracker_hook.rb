# frozen_string_literal: true

module Mia::AgentAvailability::OnlineStatusTrackerHook
  def set_status(account_id, user_id, status)
    result = super
    emit_availability(account_id, user_id)
    result
  end

  def update_presence(account_id, obj_type, obj_id)
    result = super
    emit_availability(account_id, obj_id) if obj_type == 'User'
    result
  end

  private

  def emit_availability(account_id, user_id)
    Mia::AgentAvailability::Emitter.sync_user(account_id, user_id)
  rescue StandardError => e
    Rails.logger.error("[Mia::AgentAvailability] failed to enqueue status change: #{e.class}: #{e.message}")
  end
end
