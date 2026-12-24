Rails.application.config.to_prepare do
  service = MessageTemplates::HookExecutionService
  service.prepend(MessageTemplates::SystemNoticeGreetingFilter) unless service < MessageTemplates::SystemNoticeGreetingFilter
end
