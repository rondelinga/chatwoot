# Drops the agent's favorite canned responses in the account they leave.
module AccountUserCannedResponseFavorites
  extend ActiveSupport::Concern

  included do
    after_destroy :remove_canned_response_favorites
  end

  private

  # Goes by ids: when the user is deleted, their account users are destroyed after the user is gone
  def remove_canned_response_favorites
    CannedResponseFavorite.where(account_id: account_id, user_id: user_id).delete_all
  end
end
