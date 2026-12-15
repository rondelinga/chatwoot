# frozen_string_literal: true

module ClientAbuseGuard::WidgetConversationsHook
  include ClientAbuseGuard::WidgetLogging

  def create
    process_update_contact if ClientAbuseGuard.drop_attempt?(contact: @contact, browser: browser_params)
    return if reject_widget_scam_attempt

    super
  end
end
