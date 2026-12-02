class AddManualToInboxMembers < ActiveRecord::Migration[8.0]
  def change
    add_column :inbox_members, :manual, :boolean, default: false, null: false
  end
end
