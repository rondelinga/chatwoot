require 'rails_helper'

RSpec.describe Inboxes::MembersSyncService do
  let(:account) { create(:account) }
  let(:inbox) { create(:inbox, account: account) }
  let(:team) { create(:team, account: account) }
  let(:team_agent) { create(:user, account: account, role: :agent) }
  let(:manual_agent) { create(:user, account: account, role: :agent) }

  before do
    create(:team_member, team: team, user: team_agent)
    InboxTeam.create!(inbox: inbox, team: team)
    create(:inbox_member, :manual, inbox: inbox, user: manual_agent)
  end

  it 'keeps manually added members when team membership is synced' do
    described_class.new(inbox: inbox).perform

    expect(inbox.members).to include(team_agent, manual_agent)
  end

  it 'removes synced members who are no longer on a linked team' do
    extra_agent = create(:user, account: account, role: :agent)
    create(:inbox_member, inbox: inbox, user: extra_agent)

    described_class.new(inbox: inbox).perform

    expect(inbox.members).to include(team_agent, manual_agent)
    expect(inbox.members).not_to include(extra_agent)
  end

  it 'keeps manual members when the inbox team is removed' do
    inbox.inbox_teams.destroy_all

    expect(inbox.reload.members).to include(manual_agent)
    expect(inbox.members).not_to include(team_agent)
  end
end
