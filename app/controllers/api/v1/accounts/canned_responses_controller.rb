class Api::V1::Accounts::CannedResponsesController < Api::V1::Accounts::BaseController
  include CannedResponseFavoritedAt

  before_action :fetch_canned_response, only: [:update, :destroy]
  before_action :validate_files, only: [:create, :update]

  def index
    @canned_responses = canned_responses.with_attached_files
  end

  def create
    result = save_canned_response
    return render_canned_response_error(result.error) if result.error

    @canned_response = result.canned_response
  end

  def update
    result = save_canned_response(@canned_response)
    return render_canned_response_error(result.error) if result.error

    @canned_response = result.canned_response
  end

  def destroy
    CannedResponses::DestroyService.new(canned_response: @canned_response, user: current_user).perform
    head :ok
  end

  private

  def fetch_canned_response
    @canned_response = Current.account.canned_responses.find(params[:id])
  end

  def validate_files
    return unless params.key?(:files)
    return if params[:files].is_a?(Array) && file_blobs.all?

    render_could_not_create_error(I18n.t('errors.attachments.invalid'))
  end

  def canned_response_params
    permitted = params.require(:canned_response).permit(:short_code, :content, :visibility)
    params.key?(:files) ? permitted.merge(files: file_blobs) : permitted
  end

  # An id that matches no upload this account can use resolves to nil.
  # One id past the limit is enough for the model to reject the list.
  def file_blobs
    @file_blobs ||= params[:files].uniq.first(Message::NUMBER_OF_PERMITTED_ATTACHMENTS + 1).map do |signed_id|
      AccountBlobFinder.new(Current.account).find_signed(signed_id)
    end
  end

  def scope_ids
    {
      user_ids: params[:user_ids],
      team_ids: params[:team_ids],
      inbox_ids: params[:inbox_ids]
    }
  end

  def canned_responses
    Current.account.canned_responses.listed_for(
      current_user,
      include_all: params[:all],
      inbox_id: params[:inbox_id],
      search: params[:search]
    )
  end

  def save_canned_response(canned_response = nil)
    CannedResponses::SaveService.new(
      account: Current.account,
      user: current_user,
      canned_response: canned_response,
      attributes: canned_response_params,
      scope_ids: scope_ids
    ).perform
  end

  def render_canned_response_error(error)
    render json: { error: error }, status: :unprocessable_entity
  end
end
