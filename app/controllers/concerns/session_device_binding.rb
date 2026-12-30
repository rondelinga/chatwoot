module SessionDeviceBinding
  extend ActiveSupport::Concern

  DEVICE_COLUMNS = %i[platform_name browser_name].freeze

  included do
    before_action :enforce_session_device!, if: :session_device_check?
  end

  private

  def session_device_check?
    !devise_controller? || is_a?(DeviseTokenAuth::TokenValidationsController)
  end

  def enforce_session_device!
    client_id = request.headers['client']
    return if client_id.blank? || current_user.blank?

    session = current_user.user_sessions.find_by(client_id: client_id)
    return if session.blank?

    current_device = RequestDeviceInfo.new(request).to_h.slice(*DEVICE_COLUMNS)
    return if same_device?(session, current_device)
    return unless SessionDeviceLock.enabled_for_user?(current_user)

    revoke_session_for_device_change!(session, current_device)
  end

  def same_device?(session, current_device)
    DEVICE_COLUMNS.all? { |column| session.public_send(column).blank? || session.public_send(column) == current_device[column] }
  end

  def revoke_session_for_device_change!(session, current_device)
    Rails.logger.info(
      "[SESSION_DEVICE_CHANGED] user_id=#{current_user.id} client=#{session.client_id} ip=#{request.remote_ip} " \
      "from=#{session.slice(*DEVICE_COLUMNS).values.join('/')} to=#{current_device.values.join('/')}"
    )
    current_user.update!(tokens: current_user.tokens.except(session.client_id))
    render json: { error: I18n.t('errors.session_device_changed') }, status: :unauthorized
  end
end
