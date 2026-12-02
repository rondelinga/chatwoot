# Fork-only contact routes, drawn inside the contacts scope (module contacts) of config/routes.rb.
get :outbound_inboxes, to: 'outbound_messages#inboxes'
resource :outbound_message, only: [:create]
