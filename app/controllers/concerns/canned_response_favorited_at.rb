# Tells the canned response views when the current user favorited each response, so the shared
# partial reads it without every action handing it over.
module CannedResponseFavoritedAt
  extend ActiveSupport::Concern

  included do
    helper_method :favorited_at_by_response_id
  end

  private

  def favorited_at_by_response_id
    @favorited_at_by_response_id ||= CannedResponseFavorite.favorited_at_for(current_user, Current.account)
  end
end
