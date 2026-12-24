# Fork system notices (queue status, CSAT hint) are template messages created before the contact's
# first message; they must not count as a reply, otherwise the inbox greeting is never sent.
module MessageTemplates::SystemNoticeGreetingFilter
  private

  def first_message_from_contact?
    conversation.messages.outgoing.count.zero? &&
      conversation.messages.template.without_missed_call_messages
                  .where("(messages.content_attributes #>> '{}')::jsonb -> 'system_notice' IS NULL").count.zero?
  end
end
