# Changing only the address of an email inbox keeps its mailbox credentials, so upstream's
# InboxesController#reauthorize_and_update_channel must not clear the mailbox sign-in errors.
module Api::V1::Accounts::Concerns::InboxEmailAddressUpdate
  private

  def reauthorize_and_update_channel(channel_attributes)
    channel_params = permitted_params(channel_attributes)[:channel]
    return super unless @inbox.email? && channel_params.keys == ['email']

    @inbox.channel.update!(channel_params)
  end
end
