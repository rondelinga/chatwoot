# Fork-only: keep AsyncDispatcher itself untouched for easier upstream merges.
module ForgottenConversations::AsyncDispatcherHook
  def listeners
    super + [ForgottenConversationsListener.instance]
  end
end
