Rails.application.config.to_prepare do
  OnlineStatusTracker.singleton_class.prepend(AgentActivity::OnlineStatusTrackerHook)
end
