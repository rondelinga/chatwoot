# frozen_string_literal: true

Rails.application.config.to_prepare do
  ApplicationController.include(SessionDeviceBinding) unless ApplicationController < SessionDeviceBinding
end
