# Fork-only super admin routes, drawn inside the super_admin namespace of config/routes.rb.
post 'users/:user_id/force_logout', to: 'force_logouts#logout_user', as: :user_force_logout
post 'accounts/:account_id/force_logout', to: 'force_logouts#logout_account_users', as: :account_force_logout
