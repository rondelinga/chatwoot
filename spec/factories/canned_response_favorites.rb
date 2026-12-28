# frozen_string_literal: true

FactoryBot.define do
  factory :canned_response_favorite do
    account
    user
    canned_response { association :canned_response, account: account }
  end
end
