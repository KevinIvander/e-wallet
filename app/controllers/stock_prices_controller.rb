class StockPricesController < ApplicationController
  before_action :authenticate_user!
  
  # GET /stock_prices/equities
  # Get all available stock equities
  def equities
    begin
      client = LatestStockPrice.client
      data = client.equity_all
      
      render json: {
        success: true,
        data: data,
        message: "Successfully retrieved all stock equities"
      }
    rescue LatestStockPrice::ApiError => e
      render json: {
        success: false,
        error: "API Error: #{e.message}"
      }, status: :service_unavailable
    rescue LatestStockPrice::ParseError => e
      render json: {
        success: false,
        error: "Parse Error: #{e.message}"
      }, status: :unprocessable_entity
    rescue ArgumentError => e
      render json: {
        success: false,
        error: "Configuration Error: #{e.message}"
      }, status: :unprocessable_entity
    rescue => e
      render json: {
        success: false,
        error: "Unexpected error: #{e.message}"
      }, status: :internal_server_error
    end
  end

  # GET /stock_prices/price/:symbol
  # Get price for a single stock symbol
  def price
    symbol = params[:symbol]
    
    if symbol.blank?
      return render json: {
        success: false,
        error: "Stock symbol is required"
      }, status: :bad_request
    end

    begin
      client = LatestStockPrice.client
      data = client.price(symbol.upcase)
      
      render json: {
        success: true,
        data: data,
        symbol: symbol.upcase,
        message: "Successfully retrieved price for #{symbol.upcase}"
      }
    rescue LatestStockPrice::ApiError => e
      render json: {
        success: false,
        error: "API Error: #{e.message}"
      }, status: :service_unavailable
    rescue LatestStockPrice::ParseError => e
      render json: {
        success: false,
        error: "Parse Error: #{e.message}"
      }, status: :unprocessable_entity
    rescue ArgumentError => e
      render json: {
        success: false,
        error: "Configuration Error: #{e.message}"
      }, status: :unprocessable_entity
    rescue => e
      render json: {
        success: false,
        error: "Unexpected error: #{e.message}"
      }, status: :internal_server_error
    end
  end

  # POST /stock_prices/prices
  # Get prices for multiple stock symbols
  def prices
    symbols = params[:symbols]
    
    if symbols.nil? || !symbols.is_a?(Array)
      return render json: {
        success: false,
        error: "Symbols array is required"
      }, status: :bad_request
    end

    if symbols.empty?
      return render json: {
        success: false,
        error: "At least one symbol is required"
      }, status: :bad_request
    end

    begin
      client = LatestStockPrice.client
      symbols_upcase = symbols.map(&:upcase)
      data = client.prices(symbols_upcase)
      
      render json: {
        success: true,
        data: data,
        symbols: symbols_upcase,
        count: symbols_upcase.length,
        message: "Successfully retrieved prices for #{symbols_upcase.length} symbols"
      }
    rescue LatestStockPrice::ApiError => e
      render json: {
        success: false,
        error: "API Error: #{e.message}"
      }, status: :service_unavailable
    rescue LatestStockPrice::ParseError => e
      render json: {
        success: false,
        error: "Parse Error: #{e.message}"
      }, status: :unprocessable_entity
    rescue ArgumentError => e
      render json: {
        success: false,
        error: "Configuration Error: #{e.message}"
      }, status: :unprocessable_entity
    rescue => e
      render json: {
        success: false,
        error: "Unexpected error: #{e.message}"
      }, status: :internal_server_error
    end
  end

  # GET /stock_prices/all
  # Get all available stock prices
  def all
    begin
      client = LatestStockPrice.client
      data = client.price_all
      
      render json: {
        success: true,
        data: data,
        count: data.is_a?(Array) ? data.length : 0,
        message: "Successfully retrieved all stock prices"
      }
    rescue LatestStockPrice::ApiError => e
      render json: {
        success: false,
        error: "API Error: #{e.message}"
      }, status: :service_unavailable
    rescue LatestStockPrice::ParseError => e
      render json: {
        success: false,
        error: "Parse Error: #{e.message}"
      }, status: :unprocessable_entity
    rescue ArgumentError => e
      render json: {
        success: false,
        error: "Configuration Error: #{e.message}"
      }, status: :unprocessable_entity
    rescue => e
      render json: {
        success: false,
        error: "Unexpected error: #{e.message}"
      }, status: :internal_server_error
    end
  end

  # GET /stock_prices/portfolio/:user_id
  # Get prices for user's portfolio stocks (if they have stock wallets)
  def portfolio
    user_id = params[:user_id] || current_user.id
    
    # Get all stocks that the user has in their wallet transactions
    user_stock_symbols = Transaction
      .joins("JOIN wallets ON (wallets.id = transactions.source_wallet_id OR wallets.id = transactions.target_wallet_id)")
      .joins("JOIN stocks ON stocks.id = wallets.owner_id AND wallets.owner_type = 'Stock'")
      .where("EXISTS (SELECT 1 FROM wallets user_wallets WHERE user_wallets.owner_id = ? AND user_wallets.owner_type = 'User' AND (user_wallets.id = transactions.source_wallet_id OR user_wallets.id = transactions.target_wallet_id))", user_id)
      .select("DISTINCT stocks.symbol")
      .pluck(:symbol)

    if user_stock_symbols.empty?
      return render json: {
        success: true,
        data: [],
        symbols: [],
        count: 0,
        message: "No stock portfolio found for this user"
      }
    end

    begin
      client = LatestStockPrice.client
      data = client.prices(user_stock_symbols)
      
      render json: {
        success: true,
        data: data,
        symbols: user_stock_symbols,
        count: user_stock_symbols.length,
        message: "Successfully retrieved portfolio prices for #{user_stock_symbols.length} stocks"
      }
    rescue LatestStockPrice::ApiError => e
      render json: {
        success: false,
        error: "API Error: #{e.message}"
      }, status: :service_unavailable
    rescue LatestStockPrice::ParseError => e
      render json: {
        success: false,
        error: "Parse Error: #{e.message}"
      }, status: :unprocessable_entity
    rescue ArgumentError => e
      render json: {
        success: false,
        error: "Configuration Error: #{e.message}"
      }, status: :unprocessable_entity
    rescue => e
      render json: {
        success: false,
        error: "Unexpected error: #{e.message}"
      }, status: :internal_server_error
    end
  end

  # GET /stock_prices/watchlist
  # Get prices for demo stocks in our system
  def watchlist
    # Get all stocks from our system
    stock_symbols = Stock.pluck(:symbol)
    
    if stock_symbols.empty?
      return render json: {
        success: true,
        data: [],
        symbols: [],
        count: 0,
        message: "No stocks found in system watchlist"
      }
    end

    begin
      client = LatestStockPrice.client
      data = client.prices(stock_symbols)
      
      # Enhance data with our local stock info
      enhanced_data = data.map do |stock_price|
        local_stock = Stock.find_by(symbol: stock_price['symbol'] || stock_price['Symbol'])
        if local_stock
          stock_price.merge({
            'local_name' => local_stock.name,
            'wallet_balance' => local_stock.wallet.balance,
            'transaction_count' => local_stock.wallet.transactions.count
          })
        else
          stock_price
        end
      end if data.is_a?(Array)
      
      render json: {
        success: true,
        data: enhanced_data || data,
        symbols: stock_symbols,
        count: stock_symbols.length,
        message: "Successfully retrieved watchlist prices for #{stock_symbols.length} stocks"
      }
    rescue LatestStockPrice::ApiError => e
      render json: {
        success: false,
        error: "API Error: #{e.message}"
      }, status: :service_unavailable
    rescue LatestStockPrice::ParseError => e
      render json: {
        success: false,
        error: "Parse Error: #{e.message}"
      }, status: :unprocessable_entity
    rescue ArgumentError => e
      render json: {
        success: false,
        error: "Configuration Error: #{e.message}"
      }, status: :unprocessable_entity
    rescue => e
      render json: {
        success: false,
        error: "Unexpected error: #{e.message}"
      }, status: :internal_server_error
    end
  end

  private

  def stock_price_params
    params.permit(:symbol, :user_id, symbols: [])
  end
end