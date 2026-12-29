class Api::V1::Accounts::CannedResponseFavoritesController < Api::V1::Accounts::BaseController
  before_action :fetch_canned_response, only: [:create, :destroy]

  def show
    render_favorites_count
  end

  def create
    current_user.canned_response_favorites.find_or_create_by!(account: Current.account, canned_response: @canned_response)
    render_favorites_count
  end

  def destroy
    current_user.canned_response_favorites.find_by(canned_response: @canned_response)&.destroy!
    render_favorites_count
  end

  private

  def fetch_canned_response
    @canned_response = Current.account.canned_responses.accessible_to(current_user).find(params[:canned_response_id])
  end

  # The picker lists one inbox's responses, so it takes the count across all of them from here
  def render_favorites_count
    render json: { count: CannedResponseFavorite.count_for(current_user, Current.account), limit: CannedResponseFavorite::LIMIT }
  end
end
