# Fork additions to the conversation payload, kept out of the upstream presenter: the team id,
# whether the contact resolved the conversation, the CSAT answer, and the latest message of any
# kind (activity messages and private notes included) for the chat list preview.
module Conversations::EventDataPresenterExtension
  def push_data
    data = super
    data.merge(
      meta: data[:meta].merge(team_id: team_id),
      resolved_by_contact: resolved_by_contact,
      csat_response: push_csat_response
    )
  end

  private

  def push_messages
    [messages.where(account_id: account_id).last&.push_event_data].compact
  end

  def push_csat_response
    return {} unless csat_survey_response

    { rating: csat_survey_response.rating, status: csat_response_status }
  end
end
