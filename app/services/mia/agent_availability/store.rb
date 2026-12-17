# frozen_string_literal: true

module Mia::AgentAvailability::Store
  KEY = 'MIA::AGENT_AVAILABILITY::STATUS::%<account_id>d'

  module_function

  def get(account_id, user_id)
    Redis::Alfred.hget(key(account_id), user_id.to_s)
  end

  def set(account_id, user_id, status)
    Redis::Alfred.hset(key(account_id), user_id.to_s, status)
  end

  def key(account_id)
    format(KEY, account_id: account_id.to_i)
  end
end
