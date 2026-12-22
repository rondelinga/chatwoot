# frozen_string_literal: true

module SessionDeviceLock
  ATTRIBUTE_KEY = 'session_device_lock'

  module_function

  def enabled_for?(account)
    ActiveModel::Type::Boolean.new.cast(account.internal_attributes[ATTRIBUTE_KEY]) == true
  end

  def enabled_for_user?(user)
    user.accounts.exists?(["accounts.internal_attributes ->> '#{ATTRIBUTE_KEY}' = 'true'"])
  end

  def update!(account, enabled)
    account.update!(
      internal_attributes: account.internal_attributes.merge(ATTRIBUTE_KEY => ActiveModel::Type::Boolean.new.cast(enabled))
    )
  end
end
