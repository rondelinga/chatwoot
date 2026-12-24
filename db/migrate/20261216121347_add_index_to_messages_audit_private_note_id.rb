# Deleting a message makes Postgres look up messages that reference it through this foreign key.
# Without an index that lookup scans the whole messages table on every deleted message.
class AddIndexToMessagesAuditPrivateNoteId < ActiveRecord::Migration[7.2]
  disable_ddl_transaction!

  def change
    add_index :messages, :audit_private_note_id, where: 'audit_private_note_id IS NOT NULL', algorithm: :concurrently
  end
end
