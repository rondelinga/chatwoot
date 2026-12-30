# Fork-only account routes, drawn inside the api/v1/accounts scope of config/routes.rb.
resources :inbox_team_assignments, only: [:create]
resource :inbox_manual_members, only: [:create, :destroy]

resources :agents, only: [] do
  member do
    get :inboxes
    get :teams
  end
end

resources :report_filter_presets, only: [:index, :create, :update, :destroy]
resources :routing_types, only: [:index, :create, :update, :destroy]
resource :inbox_priority_members, only: [:update]

resources :inbox_teams, only: [:show], param: :inbox_id do
  collection do
    patch :update
  end
end
resource :inbox_teams, only: [:show, :update]

resources :labels, only: [] do
  resource :pin, only: [:create, :destroy], controller: 'pinned_labels'
end

resources :canned_responses, only: [] do
  resource :favorite, only: [:create, :destroy], controller: 'canned_response_favorites'
end
resource :canned_response_favorites, only: [:show]

resource :forgotten_chats, only: [:show, :update]
