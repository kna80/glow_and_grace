class AddUniqueIndexesToIngredients < ActiveRecord::Migration[7.2]
  def change
    add_index :ingredients, :name, unique: true
    add_index :product_ingredients, [ :product_id, :ingredient_id ], unique: true
  end
end
