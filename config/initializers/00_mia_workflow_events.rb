# frozen_string_literal: true

# Runs before event_handlers so load_listeners picks up the prepended listener list.
Rails.application.config.to_prepare do
  next if AsyncDispatcher <= Mia::WorkflowEvents::AsyncDispatcherHook

  AsyncDispatcher.prepend(Mia::WorkflowEvents::AsyncDispatcherHook)
end
