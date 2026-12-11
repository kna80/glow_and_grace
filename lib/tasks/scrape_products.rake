require "open-uri"
require "nokogiri"
require "csv"

namespace :products do
  desc "Scrape product information from an educational website"

  task scrape: :environment do
    url = "https://www.scrapingcourse.com/ecommerce/"
    document = Nokogiri::HTML(URI.open(url, open_timeout: 15, read_timeout: 30))

    products = document.css("li.product")
    abort "No products found. Check website selectors." if products.empty?

    FileUtils.mkdir_p(Rails.root.join("db/data"))

    CSV.open(Rails.root.join("db/data/scraped_products.csv"), "w") do |csv|
      csv << [ "Name", "Price", "Source" ]

      products.each do |product|
        name = product.at_css(".woocommerce-loop-product__title")&.text&.strip
        price = product.at_css(".price")&.text&.strip

        next if name.blank? || price.blank?

        csv << [ name, price, url ]
        puts "Scraped: #{name} | #{price}"
      end
    end

    puts "Scraping completed!"
    puts "CSV saved to db/data/scraped_products.csv"
  end
end
