# frozen_string_literal: true

module ClientAbuseGuard::WidgetLogging
  def reject_widget_scam_attempt
    return false unless ClientAbuseGuard.drop_attempt?(contact: @contact, browser: browser_params)

    ClientAbuseGuard.block!(
      @contact,
      reason: ClientAbuseGuard.block_reason(contact: @contact, browser: browser_params)
    )
    log_blocked_widget_attempt
    render json: {}, status: :forbidden
    true
  end

  def log_blocked_widget_attempt
    ClientAbuseGuard.log_rejected_message(
      contact: @contact,
      content: params.dig(:message, :content),
      browser: browser_params,
      chat_attributes: attempted_chat_attributes
    )
  end

  def attempted_chat_attributes
    {
      user_agent: request.user_agent,
      browser: browser_params,
      message: plain_widget_param(params[:message]),
      custom_attributes: plain_widget_param(params[:custom_attributes]),
      contact_request: plain_widget_param(params[:contact]),
      labels: plain_widget_param(params[:labels]),
      contact: {
        id: @contact.id,
        name: @contact.name,
        email: @contact.email,
        phone_number: @contact.phone_number,
        identifier: @contact.identifier,
        blocked: @contact.blocked?,
        custom_attributes: @contact.custom_attributes,
        additional_attributes: @contact.additional_attributes
      }
    }
  end

  def plain_widget_param(value)
    case value
    when ActionController::Parameters
      plain_widget_param(value.to_unsafe_h)
    when Hash
      value.transform_values { |item| plain_widget_param(item) }
    when Array
      value.map { |item| plain_widget_param(item) }
    else
      value.respond_to?(:original_filename) ? value.original_filename : value
    end
  end
end
