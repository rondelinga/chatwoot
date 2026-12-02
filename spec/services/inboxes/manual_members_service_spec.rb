require 'rails_helper'

RSpec.describe Inboxes::ManualMembersService do
  let(:account) { create(:account) }
  let(:inbox) { create(:inbox, account: account) }
  let(:agent) { create(:user, account: account, role: :agent) }

  describe '#add' do
    it 'adds account agents as manual inbox members' do
      described_class.new(inbox: inbox).add([agent.id])

      member = inbox.inbox_members.find_by!(user_id: agent.id)
      expect(member.manual).to be(true)
    end

    it 'pins an existing team-derived member without duplicating them' do
      create(:inbox_member, inbox: inbox, user: agent)

      described_class.new(inbox: inbox).add([agent.id])

      expect(inbox.inbox_members.where(user_id: agent.id).count).to eq(1)
      expect(inbox.inbox_members.find_by!(user_id: agent.id).manual).to be(true)
    end

    it 'ignores users from other accounts' do
      outsider = create(:user, role: :agent)

      described_class.new(inbox: inbox).add([outsider.id])

      expect(inbox.inbox_members.where(user_id: outsider.id)).to be_empty
    end
  end

  describe '#remove' do
    it 'destroys a manual member who is not on a linked team' do
      create(:inbox_member, :manual, inbox: inbox, user: agent)

      described_class.new(inbox: inbox).remove([agent.id])

      expect(inbox.inbox_members.where(user_id: agent.id)).to be_empty
    end

    it 'clears the manual flag when the agent still belongs to a linked team' do
      team = create(:team, account: account)
      create(:team_member, team: team, user: agent)
      InboxTeam.create!(inbox: inbox, team: team)
      inbox.inbox_members.find_by!(user_id: agent.id).update!(manual: true)

      described_class.new(inbox: inbox).remove([agent.id])

      member = inbox.inbox_members.find_by!(user_id: agent.id)
      expect(member.manual).to be(false)
    end

    it 'does not remove synced members' do
      create(:inbox_member, inbox: inbox, user: agent)

      described_class.new(inbox: inbox).remove([agent.id])

      expect(inbox.inbox_members.find_by(user_id: agent.id)).to be_present
    end
  end
end
