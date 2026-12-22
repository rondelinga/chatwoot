# frozen_string_literal: true

class SuperAdmin::SessionDeviceLocksController < SuperAdmin::ApplicationController
  def update
    account = Account.find(params[:account_id])
    SessionDeviceLock.update!(account, params[:enabled])

    key = SessionDeviceLock.enabled_for?(account) ? 'enabled' : 'disabled'
    redirect_to super_admin_account_path(account), notice: I18n.t("super_admin.session_device_lock.#{key}")
  end
end
