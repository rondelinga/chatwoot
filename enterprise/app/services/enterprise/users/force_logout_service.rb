# Records the forced logout in the audit log of every account the user belongs to, like sign_in
# and sign_out. user_id is the signed out user, so the audit log shows their name; the super admin
# who did it is kept in username and comment.
module Enterprise::Users::ForceLogoutService
  private

  def log
    super
    create_audit_logs
  end

  def create_audit_logs
    account_ids = user.account_ids
    return if account_ids.empty?

    Enterprise::AuditLog.insert_all!(audit_log_rows(account_ids)) # rubocop:disable Rails/SkipsModelValidations
  end

  def audit_log_rows(account_ids)
    base_version = Enterprise::AuditLog.unscoped.auditable_finder(user.id, 'User').maximum(:version) || 0
    row = {
      auditable_id: user.id,
      auditable_type: 'User',
      user_id: user.id,
      user_type: 'User',
      username: actor.email,
      action: 'force_logout',
      comment: "Signed out by super admin #{actor.email}",
      associated_type: 'Account',
      request_uuid: SecureRandom.uuid,
      remote_address: remote_ip,
      created_at: Time.zone.now
    }

    account_ids.each_with_index.map do |account_id, index|
      row.merge(associated_id: account_id, version: base_version + index + 1)
    end
  end
end
