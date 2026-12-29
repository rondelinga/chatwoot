# frozen_string_literal: true

class SuperAdmin::ClientAbuseGuardsController < SuperAdmin::ApplicationController
  def update
    account = Account.find(params[:account_id])
    account.update_client_abuse_guard!(params[:enabled])

    redirect_to super_admin_account_path(account), notice: notice_for(account)
  end

  private

  def notice_for(account)
    key = account.client_abuse_guard_enabled? ? 'enabled' : 'disabled'
    I18n.t("super_admin.client_abuse_guard.#{key}")
  end
end
