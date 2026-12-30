# frozen_string_literal: true

# Fork-only: keep Account itself untouched for easier upstream merges.
module ClientAbuseGuard::AccountHook
  def client_abuse_guard_enabled?
    ClientAbuseGuard.enabled_for?(self)
  end

  def update_client_abuse_guard!(enabled)
    update!(
      internal_attributes: internal_attributes.merge(
        ClientAbuseGuard::ATTRIBUTE_KEY => ActiveModel::Type::Boolean.new.cast(enabled)
      )
    )
  end
end
