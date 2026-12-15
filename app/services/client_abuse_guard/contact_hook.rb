# frozen_string_literal: true

# Fork-only: keep Contact itself untouched for easier upstream merges.
module ClientAbuseGuard::ContactHook
  extend ActiveSupport::Concern

  prepended do
    before_save :block_non_numeric_client_identifier
    after_commit :resolve_chats_for_non_numeric_client_identifier, on: [:create, :update]
  end

  private

  def block_non_numeric_client_identifier
    return unless ClientAbuseGuard.enabled_for?(account)
    return unless will_save_change_to_identifier?
    return unless ClientAbuseGuard.suspicious_identifier?(identifier)

    self.blocked = true
    self.blocked_until = nil
  end

  def resolve_chats_for_non_numeric_client_identifier
    return unless ClientAbuseGuard.enabled_for?(account)
    return unless saved_change_to_identifier?
    return unless ClientAbuseGuard.suspicious_identifier?(identifier)

    ClientAbuseGuard.block!(self, reason: :identifier)
  end
end
