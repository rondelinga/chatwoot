class Api::V1::Accounts::InboxManualMembersController < Api::V1::Accounts::BaseController
  before_action :fetch_inbox

  def create
    authorize @inbox, :update?
    previous_member_ids = member_user_ids
    Inboxes::ManualMembersService.new(inbox: @inbox).add(user_ids)
    broadcast_agents_updated(previous_member_ids)
    head :ok
  end

  def destroy
    authorize @inbox, :update?
    previous_member_ids = member_user_ids
    Inboxes::ManualMembersService.new(inbox: @inbox).remove(user_ids)
    broadcast_agents_updated(previous_member_ids)
    head :ok
  end

  private

  def fetch_inbox
    @inbox = Current.account.inboxes.find(params[:inbox_id])
  end

  def user_ids
    Array(params[:user_ids]).map(&:to_i)
  end

  def member_user_ids
    InboxMember.where(inbox_id: @inbox.id).pluck(:user_id)
  end

  def broadcast_agents_updated(previous_member_ids)
    changed_ids = (previous_member_ids - member_user_ids) | (member_user_ids - previous_member_ids)

    Current.account.users.where(id: changed_ids).find_each do |user|
      Rails.configuration.dispatcher.dispatch(
        Events::Types::AGENT_UPDATED,
        Time.zone.now,
        user: user,
        account_id: Current.account.id
      )
    end
  end
end
