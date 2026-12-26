class CreateBrochures < ActiveRecord::Migration[8.1]
  def change
    create_table :brochures do |t|
      t.string :title, null: false, default: "Brochure Corporativo"
      t.string :description
      t.references :uploaded_by, foreign_key: { to_table: :users }, null: true

      t.timestamps
    end
  end
end
