Rails.application.config.to_prepare do
  presenter = Conversations::EventDataPresenter
  presenter.prepend(Conversations::EventDataPresenterExtension) unless presenter.ancestors.include?(Conversations::EventDataPresenterExtension)
end
