# frozen_string_literal: true

# Browser labels come from the `browser` gem. It reports every desktop Linux
# user agent as "Generic Linux 0". Widget clients do not use that OS, so the
# label is blocked on its own. "Chrome 1248" is not a real Chrome release and
# is blocked on its own. "Unknown" only counts with an unrecognized browser.
module ClientAbuseGuard::BrowserMask
  FAKE_CHROME_MAJOR = '1248'
  GENERIC_LINUX = 'Generic Linux'
  SPOOFED_PLATFORMS = [GENERIC_LINUX, 'Unknown'].freeze

  def suspicious_browser?(browser)
    data = browser_attributes(browser)
    return false if data.blank?

    fake_chrome?(data) || generic_linux?(data) || spoofed_browser?(data)
  end

  def suspicious_conversation_browser?(conversation)
    return false if conversation.blank?

    suspicious_browser?(browser_payload(conversation))
  end

  def browser_attributes(browser)
    return unless browser.is_a?(Hash)

    browser.with_indifferent_access
  end

  def browser_payload(conversation)
    attributes = conversation.additional_attributes
    return unless attributes.is_a?(Hash)

    browser_attributes(attributes.with_indifferent_access[:browser])
  end

  def fake_chrome?(browser)
    browser[:browser_name].to_s == 'Chrome' && version_major(browser[:browser_version]) == FAKE_CHROME_MAJOR
  end

  def generic_linux?(browser)
    browser[:platform_name].to_s == GENERIC_LINUX && zero_version?(browser[:platform_version])
  end

  def spoofed_browser?(browser)
    unknown_browser?(browser) && spoofed_platform?(browser)
  end

  def unknown_browser?(browser)
    browser[:browser_name].to_s == 'Unknown Browser' && zero_version?(browser[:browser_version])
  end

  def spoofed_platform?(browser)
    SPOOFED_PLATFORMS.include?(browser[:platform_name].to_s) && zero_version?(browser[:platform_version])
  end

  def version_major(version)
    version.to_s.strip.split('.').first
  end

  def zero_version?(version)
    parts = version.to_s.strip.split('.')
    parts.present? && parts.all? { |part| part.match?(/\A0+\z/) }
  end
end
