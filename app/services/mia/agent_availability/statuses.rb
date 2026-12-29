# frozen_string_literal: true

module Mia::AgentAvailability::Statuses
  ALLOWED = %w[online busy offline].freeze

  module_function

  def snapshot(account_id)
    AccountUser.where(account_id: account_id).includes(:user).filter_map do |account_user|
      status = account_user.availability_status
      next unless ALLOWED.include?(status)

      {
        'agent_id' => account_user.user_id,
        'availability_status' => status,
        'name' => account_user.user.name
      }
    end
  end

  def for_user(account_id, user_id)
    account_user = AccountUser.find_by(account_id: account_id, user_id: user_id)
    return unless account_user

    status = account_user.availability_status
    status if ALLOWED.include?(status)
  end
end
