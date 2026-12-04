class ProductIngredient < ApplicationRecord
  belongs_to :product
  belongs_to :ingredient

  validates :ingredient_id, uniqueness: { scope: :product_id }
end
