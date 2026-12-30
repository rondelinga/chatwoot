# Applies changed settings to the chats that are already open.
class ForgottenConversations::RefreshAccountJob < ApplicationJob
  SETTINGS_EVENT = 'forgotten_chats.settings_updated'.freeze

  queue_as :default

  def perform(account)
    ActionCableBroadcastJob.perform_later(account.users.pluck(:pubsub_token), SETTINGS_EVENT, { account_id: account.id })
    return unless account.forgotten_chats_settings['enabled']

    account.conversations.open.where.not(assignee_id: nil).find_in_batches do |conversations|
      ActiveJob.perform_all_later(conversations.map { |conversation| ForgottenConversations::CheckJob.new(conversation) })
    end
  end
end
