# Signs out every user of an account for a super admin. Runs as a job because a large account
# means a token update, push cleanup and websocket broadcasts per user.
class Users::ForceLogoutAccountJob < ApplicationJob
  queue_as :high

  def perform(account, actor, remote_ip = nil)
    # The super admin may be a member too; signing them out would end the session they act from
    account.users.where.not(id: actor.id).find_each do |user|
      Users::ForceLogoutService.new(user: user, actor: actor, remote_ip: remote_ip, account: account).perform
    end
  end
end
