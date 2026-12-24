# frozen_string_literal: true

Rails.application.config.to_prepare do
  OnlineStatusTracker.singleton_class.prepend(Mia::AgentAvailability::OnlineStatusTrackerHook)
end
