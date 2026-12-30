class AddPreviousEmailsToChannelEmail < ActiveRecord::Migration[8.0]
  def change
    add_column :channel_email, :previous_emails, :string, array: true, default: [], null: false
  end
end
