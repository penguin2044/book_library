class CreateWorks < ActiveRecord::Migration[8.1]
  def change
    create_table :works do |t|
      t.string :title
      t.integer :first_publish_year
      t.string :ol_id
      t.references :author, null: false, foreign_key: true

      t.timestamps
    end
  end
end
