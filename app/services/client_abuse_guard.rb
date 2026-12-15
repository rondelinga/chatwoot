# frozen_string_literal: true

# Fork-only scam filter. The contact identifier on the user card is a numeric
# client id. A non-numeric value is someone typing a role or a name into that
# field. Browser masks live in BrowserMask.
module ClientAbuseGuard
  GUARD_KEY = :client_abuse_guard
  ATTRIBUTE_KEY = 'client_abuse_guard'

  extend BrowserMask

  module_function

  def enabled_for?(account)
    return false if account.blank?

    ActiveModel::Type::Boolean.new.cast(account.internal_attributes[ATTRIBUTE_KEY]) == true
  end

  def suspicious_identifier?(identifier)
    value = identifier.to_s
    return false if value.empty?

    !value.match?(/\A[0-9]+\z/)
  end

  def drop_attempt?(contact:, browser:)
    rejection_reasons(contact: contact, browser: browser).any?
  end

  def block_reason(contact:, browser:)
    return :identifier if suspicious_identifier?(contact&.identifier)
    return :browser if suspicious_browser?(browser)

    :blocked
  end

  def rejection_reasons(contact:, browser:)
    return [] unless enabled_for?(contact&.account)

    reasons = []
    reasons << identifier_reason(contact) if suspicious_identifier?(contact&.identifier)
    reasons << browser_reason(browser) if suspicious_browser?(browser)
    reasons << already_blocked_reason(contact, browser) if reasons.empty? && contact&.blocked?
    reasons
  end

  def log_rejected_message(contact:, content:, browser:, chat_attributes:)
    reasons = rejection_reasons(contact: contact, browser: browser)
    Rails.logger.info(
      '[ClientAbuseGuard] ' \
      "Клиент #{contact.id} не смог начать чат и отправить сообщение, потому что он скамер: " \
      "#{reasons.join('; ')}. В запросе #{browser_label(browser)}. " \
      "Сообщение: #{content.inspect}. Атрибуты: #{chat_attributes.to_json}"
    )
  end

  def block!(contact, reason:)
    return unless enabled_for?(contact&.account)
    return if contact.blank? || !contact.persisted? || blocking?

    Thread.current[GUARD_KEY] = true
    begin
      was_blocked = contact.blocked?
      mark_blocked!(contact)
      log_block(contact, reason) unless was_blocked
      resolve_open_conversations(contact)
    ensure
      Thread.current[GUARD_KEY] = nil
    end
  end

  def blocking?
    Thread.current[GUARD_KEY]
  end

  def mark_blocked!(contact)
    return if contact.blank? || contact.blocked?

    contact.update!(blocked: true, blocked_until: nil)
  end

  def identifier_reason(contact)
    "идентификатор #{contact.identifier.inspect} не является числовым id клиента"
  end

  def browser_reason(browser)
    "сработала маска браузера и ОС: #{browser_label(browser)}"
  end

  def already_blocked_reason(contact, browser)
    "контакт уже заблокирован фильтром (идентификатор #{contact.identifier.inspect}, #{browser_label(browser)})"
  end

  def browser_label(browser)
    data = browser_attributes(browser)
    return 'браузер и ОС не переданы' if data.blank?

    "браузер #{data[:browser_name]} #{data[:browser_version]}, ОС #{data[:platform_name]} #{data[:platform_version]}"
  end

  def resolve_open_conversations(contact)
    contact.conversations.where.not(status: :resolved).find_each(&:resolved!)
  end

  def log_block(contact, reason)
    Rails.logger.info(
      "Client abuse guard blocked contact=#{contact.id} account=#{contact.account_id} reason=#{reason}"
    )
  end
end
