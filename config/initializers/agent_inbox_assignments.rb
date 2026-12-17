# frozen_string_literal: true

# Fork-only: keep agent inbox/team assignment out of the upstream AgentsController.
Rails.application.config.to_prepare do
  AgentInboxAssignments.install!
end
