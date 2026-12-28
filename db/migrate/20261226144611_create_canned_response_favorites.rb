class CreateCannedResponseFavorites < ActiveRecord::Migration[8.0]
  def change
    create_table :canned_response_favorites do |t|
      t.references :account, null: false
      t.references :user, null: false, index: false, foreign_key: true
      t.references :canned_response, null: false, foreign_key: true
      t.timestamps
    end

    add_index :canned_response_favorites, [:user_id, :canned_response_id],
              unique: true, name: 'index_canned_response_favorites_on_user_and_response'
  end
end
