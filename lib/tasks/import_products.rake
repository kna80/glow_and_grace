require "net/http"
require "json"

namespace :products do
  desc "Import beauty products from DummyJSON API"

  task import_api: :environment do
    url = URI("https://dummyjson.com/products/category/beauty")

    response = Net::HTTP.get_response(url)

    unless response.is_a?(Net::HTTPSuccess)
      abort "API request failed: #{response.code}"
    end

    data = JSON.parse(response.body)

    category = Category.find_by!(name: "Makeup")

    imported = 0
    skipped = 0

    Product.transaction do
      data.fetch("products").each do |item|
        if Product.exists?(name: item.fetch("title"))
          skipped += 1
          next
        end

        Product.create!(
          name: item.fetch("title"),
          description: item.fetch("description"),
          price: item.fetch("price"),
          stock_quantity: item.fetch("stock"),
          category: category,
          active: true
        )

        imported += 1
        puts "Imported: #{item['title']}"
      end
    end

    puts "Import completed successfully!"
    puts "New products: #{imported}"
    puts "Skipped existing products: #{skipped}"
    puts "Total products: #{Product.count}"
  end
end
