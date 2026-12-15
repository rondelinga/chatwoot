# frozen_string_literal: true

# Fork-only: keep Conversation itself untouched for easier upstream merges.
module ClientAbuseGuard::ConversationHook
  extend ActiveSupport::Concern

  prepended do
    after_commit :block_contact_for_suspicious_browser, on: [:create, :update]
  end

  def determine_conversation_status
    if ClientAbuseGuard.enabled_for?(account) && ClientAbuseGuard.suspicious_conversation_browser?(self)
      ClientAbuseGuard.block!(contact, reason: :browser)
    end

    super
  end

  private

  def block_contact_for_suspicious_browser
    return unless ClientAbuseGuard.enabled_for?(account)
    return unless ClientAbuseGuard.suspicious_conversation_browser?(self)
    return if resolved? && contact&.blocked?

    ClientAbuseGuard.block!(contact, reason: :browser)
  end
end
