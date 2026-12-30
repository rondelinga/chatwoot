# Lets admins change the address of an email inbox. The former address is kept in previous_emails
# because older messages in the inbox still name it and replies must not copy it.
module ChannelEmailAddressChange
  extend ActiveSupport::Concern

  included do
    validates :email, format: { with: Devise.email_regexp }, if: :will_save_change_to_email?
    validate :email_unique_ignoring_case, if: :will_save_change_to_email?

    before_save :remember_previous_email, if: :email_address_changed?
  end

  private

  # Inbound mail finds the inbox by lower(email), so addresses must not differ only in letter case.
  # Exact matches are left to the upstream uniqueness validation, so the error is not added twice.
  def email_unique_ignoring_case
    emails = self.class.arel_table[:email]
    taken = self.class.where.not(id: id).where(emails.lower.eq(email.to_s.downcase)).where.not(email: email).exists?
    errors.add(:email, :taken) if taken
  end

  def email_address_changed?
    persisted? && will_save_change_to_email? && !email.casecmp?(email_in_database)
  end

  def remember_previous_email
    former_email = email_in_database
    kept_emails = previous_emails.reject { |address| address.casecmp?(email) || address.casecmp?(former_email) }
    self.previous_emails = kept_emails + [former_email]
  end
end
