# Pins self-hosted installs to enterprise and stops CheckNewVersionsJob from
# overwriting INSTALLATION_PRICING_PLAN from Hub (which returns community without a license).
class EnableEnterprisePricingPlanAndDisableHubPlanSync < ActiveRecord::Migration[7.2]
  def up
    upsert_installation_config(name: 'INSTALLATION_PRICING_PLAN', value: 'enterprise', locked: true)
    upsert_installation_config(name: 'INSTALLATION_PRICING_PLAN_QUANTITY', value: 10_000, locked: true)
    upsert_installation_config(name: 'DISABLE_CHATWOOT_HUB_PLAN_SYNC', value: true, locked: false)
  end

  def down
    upsert_installation_config(name: 'INSTALLATION_PRICING_PLAN', value: 'community', locked: true)
    upsert_installation_config(name: 'INSTALLATION_PRICING_PLAN_QUANTITY', value: 0, locked: true)
    upsert_installation_config(name: 'DISABLE_CHATWOOT_HUB_PLAN_SYNC', value: false, locked: false)
  end

  private

  def upsert_installation_config(name:, value:, locked:)
    config = InstallationConfig.find_or_initialize_by(name: name)
    config.value = value
    config.locked = locked
    config.save!
  end
end
