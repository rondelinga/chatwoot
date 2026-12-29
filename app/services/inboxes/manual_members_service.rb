class Inboxes::ManualMembersService
  pattr_initialize [:inbox!]

  def add(user_ids)
    account_user_ids = inbox.account.users.where(id: Array(user_ids)).ids
    return if account_user_ids.empty?

    changed = false
    account_user_ids.each do |user_id|
      member = inbox.inbox_members.find_or_initialize_by(user_id: user_id)
      next if member.manual?

      member.manual = true
      member.save!
      changed = true
    end
    inbox.update_account_cache if changed
  end

  def remove(user_ids)
    team_user_ids = team_derived_user_ids
    changed = false

    inbox.inbox_members.manual.where(user_id: Array(user_ids)).find_each do |member|
      if team_user_ids.include?(member.user_id)
        member.update!(manual: false)
      else
        member.destroy!
      end
      changed = true
    end
    inbox.update_account_cache if changed
  end

  private

  def team_derived_user_ids
    TeamMember
      .joins(team: :inbox_teams)
      .where(inbox_teams: { inbox_id: inbox.id })
      .distinct
      .pluck(:user_id)
  end
end
