class AddVisibilityAndUserToDocuments < ActiveRecord::Migration[8.1]
  def change
    add_reference :documents, :user, null: true, foreign_key: true
    add_column :documents, :visibility, :integer, null: false, default: 1
    add_index :documents, :visibility
  end
end
