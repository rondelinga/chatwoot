class ChatQueue::Queue::UrgentHeadService
  pattr_initialize [:account!, :skipped_lane_keys!]

  Choice = Struct.new(:entry, :agent, keyword_init: true)

  def perform
    agents = available_agents
    return if agents.empty?

    counts = AgentActiveChatLimits.open_counts(account, agents.map(&:id))
    choices = agents.filter_map do |agent|
      entry = oldest_priority_entry(agent)
      Choice.new(entry: entry, agent: agent) if entry
    end
    choices.min_by { |choice| choice_sort_key(choice, counts) }
  end

  private

  def choice_sort_key(choice, counts)
    [choice.entry.queued_at, choice.entry.id, counts.fetch(choice.agent.id, 0), choice.agent.id]
  end

  def available_agents
    ids = available_user_ids(urgent_inboxes_by_user.keys)
    return [] if ids.empty?

    User.where(id: ids).to_a
  end

  def oldest_priority_entry(agent)
    inbox_ids = urgent_inboxes_by_user[agent.id]
    return if inbox_ids.blank?

    queue = ConversationQueue.arel_table
    excluding_skipped_lanes(waiting_entries.where(queue[:inbox_id].in(inbox_ids)))
      .order(queue[:queued_at].asc, queue[:id].asc)
      .first
  end

  def urgent_inboxes_by_user
    @urgent_inboxes_by_user ||= build_urgent_inboxes
  end

  def build_urgent_inboxes
    grouped = Hash.new { |hash, key| hash[key] = [] }
    urgent_membership_rows.each do |user_id, inbox_id|
      grouped[user_id] << inbox_id
    end
    grouped
  end

  def urgent_membership_rows
    InboxMember.where(urgent: true, inbox_id: queued_inbox_ids).pluck(:user_id, :inbox_id)
  end

  def available_user_ids(user_ids)
    online_ids = online_user_ids & user_ids
    return [] if online_ids.empty?

    online_ids - AgentActiveChatLimits.over_limit_ids(account, online_ids)
  end

  def online_user_ids
    (OnlineStatusTracker.get_available_users(account.id) || {})
      .select { |_id, status| status == 'online' }
      .keys
      .map(&:to_i)
  end

  def queued_inbox_ids
    ConversationQueue.for_account(account.id).waiting.unscope(:order).distinct.pluck(:inbox_id)
  end

  def waiting_entries
    ConversationQueue.for_account(account.id).waiting.unscope(:order).joins(:conversation)
  end

  def excluding_skipped_lanes(scope)
    exclude_skipped_inboxes(exclude_skipped_teams(scope))
  end

  def exclude_skipped_teams(scope)
    return scope if skipped_team_ids.empty?

    team_id = Conversation.arel_table[:team_id]
    scope.where(team_id.eq(nil).or(team_id.not_in(skipped_team_ids)))
  end

  def exclude_skipped_inboxes(scope)
    return scope if skipped_inbox_ids.empty?

    team_id = Conversation.arel_table[:team_id]
    inbox_id = ConversationQueue.arel_table[:inbox_id]
    scope.where(team_id.not_eq(nil).or(inbox_id.not_in(skipped_inbox_ids)))
  end

  def skipped_team_ids
    skipped_lane_keys.filter_map { |kind, id| id if kind == :team }
  end

  def skipped_inbox_ids
    skipped_lane_keys.filter_map { |kind, id| id if kind == :inbox }
  end
end
