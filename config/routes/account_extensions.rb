# Fork-only account routes, drawn inside the api/v1/accounts scope of config/routes.rb.
resources :inbox_team_assignments, only: [:create]
resource :inbox_manual_members, only: [:create, :destroy]

resources :agents, only: [] do
  member do
    get :inboxes
    get :teams
  end
end
