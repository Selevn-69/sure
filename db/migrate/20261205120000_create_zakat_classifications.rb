class CreateZakatClassifications < ActiveRecord::Migration[8.1]
  def change
    create_table :zakat_classifications, id: :uuid do |t|
      t.references :account, type: :uuid, null: false, index: { unique: true }, foreign_key: { on_delete: :cascade }
      t.string :category, null: false
      t.decimal :grams, precision: 19, scale: 4
      t.decimal :karat, precision: 4, scale: 2

      t.timestamps
    end
  end
end
