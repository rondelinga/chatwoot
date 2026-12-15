# frozen_string_literal: true

# Fork-only scam filter. Prepended here so Contact and Conversation stay free of fork edits.
Rails.application.config.to_prepare do
  Account.prepend(ClientAbuseGuard::AccountHook) unless Account < ClientAbuseGuard::AccountHook
  Contact.prepend(ClientAbuseGuard::ContactHook) unless Contact < ClientAbuseGuard::ContactHook
  Conversation.prepend(ClientAbuseGuard::ConversationHook) unless Conversation < ClientAbuseGuard::ConversationHook
  unless Api::V1::Widget::ConversationsController < ClientAbuseGuard::WidgetConversationsHook
    Api::V1::Widget::ConversationsController.prepend(ClientAbuseGuard::WidgetConversationsHook)
  end
  unless Api::V1::Widget::MessagesController < ClientAbuseGuard::WidgetMessagesHook
    Api::V1::Widget::MessagesController.prepend(ClientAbuseGuard::WidgetMessagesHook)
  end
end
