# frozen_string_literal: true

# Fork-only agent inbox/team assignment. Attached in config/initializers/agent_inbox_assignments.rb
# so the upstream AgentsController and InboxMember stay untouched.
module AgentInboxAssignments
  def self.install!
    prepend_once(Api::V1::Accounts::AgentsController, AgentsControllerExtension)
    InboxMember.include(InboxMemberManual) unless InboxMember.include?(InboxMemberManual)
  end

  def self.prepend_once(klass, mod)
    klass.prepend(mod) unless klass.ancestors.include?(mod)
  end

  module InboxMemberManual
    extend ActiveSupport::Concern

    included do
      scope :manual, -> { where(manual: true) }
    end
  end

  module AgentsControllerExtension
    def inboxes
      render json: { inboxes: @agent.inboxes.where(account_id: Current.account.id) }
    end

    def teams
      render json: { teams: @agent.teams }
    end

    def update
      super
      update_teams if agent_params[:team_ids]
      update_inboxes if agent_params[:inbox_ids]
    end

    private

    def allowed_agent_params
      super + [{ inbox_ids: [] }, { team_ids: [] }]
    end

    def update_teams
      ids = agent_params[:team_ids].map(&:to_i)
      @agent.team_members.where.not(team_id: ids).destroy_all
      ids.each { |team_id| @agent.team_members.find_or_create_by(team_id: team_id) }
    end

    def update_inboxes
      selected_ids = Current.account.inboxes.where(id: Array(agent_params[:inbox_ids])).ids
      account_inbox_ids = Current.account.inboxes.select(:id)
      current_ids = @agent.inbox_members.where(inbox_id: account_inbox_ids).pluck(:inbox_id)
      manual_ids = @agent.inbox_members.manual.where(inbox_id: account_inbox_ids).pluck(:inbox_id)

      add_manual_inbox_memberships(selected_ids - current_ids)
      remove_manual_inbox_memberships(manual_ids - selected_ids)
    end

    def add_manual_inbox_memberships(inbox_ids)
      Current.account.inboxes.where(id: inbox_ids).find_each do |inbox|
        Inboxes::ManualMembersService.new(inbox: inbox).add([@agent.id])
      end
    end

    def remove_manual_inbox_memberships(inbox_ids)
      Current.account.inboxes.where(id: inbox_ids).find_each do |inbox|
        Inboxes::ManualMembersService.new(inbox: inbox).remove([@agent.id])
      end
    end
  end
end
