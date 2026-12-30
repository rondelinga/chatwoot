# Fork-only: plugs forgotten chats into upstream classes without editing them.
# Runs before event_handlers so load_listeners picks up the prepended listener list.
Rails.application.config.to_prepare do
  Account.include(AccountForgottenChats) unless Account.include?(AccountForgottenChats)
  AsyncDispatcher.prepend(ForgottenConversations::AsyncDispatcherHook) unless AsyncDispatcher <= ForgottenConversations::AsyncDispatcherHook
end
