class CreateEditions < ActiveRecord::Migration[8.1]
  def change
    create_table :editions do |t|
      t.string :title
      t.string :isbn
      t.string :publisher
      t.string :publish_date
      t.integer :pages
      t.string :ol_id
      t.references :work, null: false, foreign_key: true

      t.timestamps
    end
  end
end
