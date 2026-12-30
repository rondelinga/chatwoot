class Api::V1::Accounts::ForgottenChatsController < Api::V1::Accounts::BaseController
  before_action :check_admin_authorization?, only: [:update]

  def show
    render_forgotten_chats
  end

  def update
    Current.account.update!(forgotten_chats: Current.account.forgotten_chats_settings.merge(settings_params.to_h))
    render_forgotten_chats
  end

  private

  def render_forgotten_chats
    render json: {
      settings: Current.account.forgotten_chats_settings,
      server_time: Time.current.to_f,
      conversations: waiting_states.map(&:payload)
    }
  end

  def waiting_states
    return [] unless Current.account.forgotten_chats_settings['enabled']

    conversations = Current.account.conversations.open.assigned_to(current_user).includes(:inbox)
    ForgottenConversations::WaitingStateFinder.new(account: Current.account, conversations: conversations).perform
  end

  def settings_params
    params.permit(*AccountForgottenChats::FORGOTTEN_CHATS_DEFAULTS.keys)
  end
end
