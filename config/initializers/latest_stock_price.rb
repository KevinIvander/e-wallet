# Autoload LatestStockPrice library
Rails.application.config.autoload_paths += [Rails.root.join('lib')]

# Preload the library
require Rails.root.join('lib', 'latest_stock_price')

# Make it available globally
Rails.application.config.after_initialize do
  Object.const_set('StockPrice', LatestStockPrice)
end