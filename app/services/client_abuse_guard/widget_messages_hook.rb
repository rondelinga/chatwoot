# frozen_string_literal: true

module ClientAbuseGuard::WidgetMessagesHook
  include ClientAbuseGuard::WidgetLogging

  def prevent_reply_to_resolved_conversation
    return if reject_widget_scam_attempt

    super
  end

  def set_conversation
    return if ClientAbuseGuard.drop_attempt?(contact: @contact, browser: browser_params)

    super
  end

  def check_conversation_status
    return if reject_widget_scam_attempt

    super
  end
end
