# frozen_string_literal: true

# to_prepare runs before I18n::Railtie copies config/locales onto I18n.load_path
# (that copy is in after_initialize). Account includes CacheKeys, which loads
# Team and Label at that moment, and those models call I18n.t while the class
# is being defined. The validation message is then stuck as
# "Translation missing: en.errors.validations.presence".
# Initialize I18n here, after the other initializers have configured it.
# The railtie call is idempotent, so its own after_initialize hook does nothing.
I18n::Railtie.initialize_i18n(Rails.application)
