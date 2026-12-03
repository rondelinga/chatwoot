# Fork translations (config/locales/fork.<locale>.yml) add to and override the upstream ones, so they
# go to the end of the load path: by name alone fork.ru.yml would load before ru.yml and lose to it.
Rails.application.config.after_initialize do
  fork_files = Rails.root.glob('config/locales/fork.*.yml').map(&:to_s)
  I18n.load_path = I18n.load_path.reject { |path| fork_files.include?(path.to_s) } + fork_files
  I18n.backend.reload!
end
