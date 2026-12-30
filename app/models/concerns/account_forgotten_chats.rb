# Settings of the forgotten chats alert: chats left without a reply for too long.
module AccountForgottenChats
  extend ActiveSupport::Concern

  FORGOTTEN_CHATS_DEFAULTS = {
    'enabled' => false,
    'warning_after' => 3,
    'critical_after' => 7,
    'repeat_interval' => 2,
    'max_notifications' => 3,
    'warning_color' => '#FFC53D',
    'critical_color' => '#E5484D'
  }.freeze
  MINUTES_SCHEMA = { 'type': 'integer', 'minimum': 1, 'maximum': 1440 }.freeze
  COLOR_SCHEMA = { 'type': 'string', 'pattern': '^#[0-9a-fA-F]{6}$' }.freeze
  FORGOTTEN_CHATS_SCHEMA = {
    'type': 'object',
    'properties': {
      'enabled': { 'type': 'boolean' },
      'warning_after': MINUTES_SCHEMA,
      'critical_after': MINUTES_SCHEMA,
      'repeat_interval': MINUTES_SCHEMA,
      'max_notifications': { 'type': 'integer', 'minimum': 1, 'maximum': 100 },
      'warning_color': COLOR_SCHEMA,
      'critical_color': COLOR_SCHEMA
    },
    'additionalProperties': false
  }.to_json.freeze

  included do
    store_accessor :settings, :forgotten_chats

    validates_with JsonSchemaValidator,
                   schema: FORGOTTEN_CHATS_SCHEMA,
                   attribute_resolver: ->(account) { account.forgotten_chats_settings }
    validate :forgotten_chats_thresholds_in_order

    after_update_commit :refresh_forgotten_chats, if: :saved_change_to_forgotten_chats?
  end

  def forgotten_chats_settings
    FORGOTTEN_CHATS_DEFAULTS.merge(forgotten_chats || {})
  end

  private

  def forgotten_chats_thresholds_in_order
    warning_after, critical_after = forgotten_chats_settings.values_at('warning_after', 'critical_after')
    return unless warning_after.is_a?(Integer) && critical_after.is_a?(Integer)
    return if critical_after > warning_after

    errors.add(:base, I18n.t('errors.account.forgotten_chats.thresholds'))
  end

  def refresh_forgotten_chats
    ForgottenConversations::RefreshAccountJob.perform_later(self)
  end
end
