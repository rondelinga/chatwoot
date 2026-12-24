# frozen_string_literal: true

# Fork-only: keep AsyncDispatcher itself untouched for easier upstream merges.
module Mia::WorkflowEvents::AsyncDispatcherHook
  def listeners
    super + [Mia::WorkflowEventsListener.instance]
  end
end
