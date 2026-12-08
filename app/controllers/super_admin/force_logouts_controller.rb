class SuperAdmin::ForceLogoutsController < SuperAdmin::ApplicationController
  def logout_user
    user = User.find(params[:user_id])
    Users::ForceLogoutService.new(user: user, actor: current_super_admin, remote_ip: request.remote_ip).perform

    redirect_back(fallback_location: super_admin_user_path(user), notice: I18n.t('super_admin.force_logout.user.done', email: user.email))
  end

  def logout_account_users
    account = Account.find(params[:account_id])
    Users::ForceLogoutAccountJob.perform_later(account, current_super_admin, request.remote_ip)

    redirect_back(fallback_location: super_admin_account_path(account), notice: I18n.t('super_admin.force_logout.account.started'))
  end
end
