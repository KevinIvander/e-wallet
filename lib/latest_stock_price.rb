require_relative 'latest_stock_price/client'

module LatestStockPrice
  def self.client(api_key = nil)
    Client.new(api_key)
  end
end