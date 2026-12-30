# Since when a chat is waiting, and for whom: the customer waits for a reply, or the agent wrote last and the customer is silent.
class ForgottenConversations::WaitingState
  AWAITING_REPLY = 'awaiting_reply'.freeze
  CUSTOMER_SILENT = 'customer_silent'.freeze

  attr_reader :conversation, :reason, :since

  def initialize(conversation:, reason:, since:)
    @conversation = conversation
    @reason = reason
    @since = since
  end

  # The agent cannot make a silent customer answer, so such chats are only highlighted
  def alert?
    reason == AWAITING_REPLY
  end

  # Alerts are counted per episode: a reply or another assignee starts a new one
  def episode
    [conversation.id, conversation.assignee_id, reason, since.to_i].join(':')
  end

  def payload
    { id: conversation.display_id, reason: reason, since: since.to_f }
  end
end
