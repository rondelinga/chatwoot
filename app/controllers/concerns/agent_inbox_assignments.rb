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
      previous_inbox_ids = account_inbox_memberships.pluck(:inbox_id)
      super
      update_teams if agent_params[:team_ids]
      update_inboxes(previous_inbox_ids) if agent_params[:inbox_ids]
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

    def account_inbox_memberships
      @agent.inbox_members.where(inbox_id: Current.account.inboxes.select(:id))
    end

    def update_inboxes(previous_inbox_ids)
      selected_ids = Current.account.inboxes.where(id: Array(agent_params[:inbox_ids])).ids
      manual_ids = account_inbox_memberships.manual.pluck(:inbox_id)

      add_manual_inbox_memberships(selected_ids - previous_inbox_ids)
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
