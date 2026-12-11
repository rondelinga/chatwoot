class ChatQueue::QueueService
  pattr_initialize [:account!]

  def add_to_queue(conversation)
    validator = ChatQueue::Queue::ValidationService.new(account: account)
    return false unless validator.valid_for_queue?(conversation)

    entry_service.prepare_for_queue!(conversation)
    true
  end

  def assign_from_queue
    return log_queue_disabled unless account.queue_enabled?

    entry = fetch_service.fetch_queue_entry
    return nil unless entry

    selector = ChatQueue::Agents::SelectorService.new(account: account)
    agent = selector.pick_best_agent_for(entry.conversation)
    return log_no_agent(entry.conversation_id) unless agent

    assign_entry(entry, agent)
  end

  def assign_priority_from_queue!(agent, conv_id)
    return log_queue_disabled_specific(conv_id) unless account.queue_enabled?
    return log_agent_offline(conv_id, agent) unless agent_online?(agent)
    return log_not_allowed(conv_id, agent) unless priority_collaborator?(agent, conv_id)

    entry = fetch_service.fetch_specific_entry(conv_id)
    return nil unless entry

    assign_entry(entry, agent)
  end

  def assign_specific_from_queue!(agent, conv_id)
    return log_queue_disabled_specific(conv_id) unless account.queue_enabled?
    return log_agent_offline(conv_id, agent) unless agent_online?(agent)

    entry = fetch_service.fetch_specific_entry(conv_id)
    return nil unless entry

    conversation = entry.conversation
    perms = ChatQueue::Agents::PermissionsService.new(account: account)
    return log_not_allowed(conv_id, agent) unless perms.allowed?(conversation, agent)

    assign_entry(entry, agent)
  end

  def remove_from_queue(conversation, reason: :other)
    ChatQueue::Queue::RemovalService.new(account: account, conversation: conversation, reason: reason).remove!
  end

  def online_agents_list
    ChatQueue::Agents::OnlineAgentsService.new(account: account).list
  end

  def queue_size
    fetch_service.queue_size
  end

  private

  def entry_service
    @entry_service ||= ChatQueue::Queue::EntryService.new(account: account)
  end

  def fetch_service
    @fetch_service ||= ChatQueue::Queue::FetchService.new(account: account)
  end

  def priority_collaborator?(agent, conv_id)
    inbox_id = Conversation.where(id: conv_id).pick(:inbox_id)
    return false if inbox_id.blank?

    InboxMember.exists?(inbox_id: inbox_id, user_id: agent.id, urgent: true)
  end

  def agent_online?(agent)
    return false if agent.blank?

    statuses = OnlineStatusTracker.get_available_users(account.id) || {}
    statuses[agent.id.to_s] == 'online'
  end

  def assign_entry(entry, agent)
    ChatQueue::Queue::AssignmentService.new(account: account, entry: entry, agent: agent).assign!
  end

  def log_queue_disabled
    Rails.logger.info('[QUEUE][assign] Queue disabled')
    nil
  end

  def log_queue_disabled_specific(conv_id)
    Rails.logger.info("[QUEUE][assign][conv=#{conv_id}] Queue disabled")
    nil
  end

  def log_agent_offline(conv_id, agent)
    Rails.logger.info("[QUEUE][assign][conv=#{conv_id}] Agent #{agent&.id} offline")
    nil
  end

  def log_not_allowed(conv_id, agent)
    Rails.logger.info("[QUEUE][assign][conv=#{conv_id}] Agent #{agent.id} not allowed")
    nil
  end

  def log_no_agent(conv_id)
    Rails.logger.info("[QUEUE][assign][conv=#{conv_id}] No agent selected")
    nil
  end
end
