class AddVisibilityToCannedResponses < ActiveRecord::Migration[8.0]
  def change
    # The fork added both columns earlier (created_by_id as integer); keep them as they are
    add_column :canned_responses, :visibility, :integer, default: 0, null: false, if_not_exists: true
    add_column :canned_responses, :created_by_id, :bigint, if_not_exists: true
  end
end
