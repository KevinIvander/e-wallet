class Api::V1::StockPricesController < ApplicationController
  before_action :authenticate_user!
  
  # GET /api/v1/stock_prices/equities
  def equities
    begin
      client = LatestStockPrice.client
      data = client.equity_all
      
      render json: {
        success: true,
        data: data,
        message: "Successfully retrieved all stock equities",
        version: "v1"
      }
    rescue LatestStockPrice::ApiError => e
      render json: {
        success: false,
        error: "API Error: #{e.message}",
        version: "v1"
      }, status: :service_unavailable
    rescue LatestStockPrice::ParseError => e
      render json: {
        success: false,
        error: "Parse Error: #{e.message}",
        version: "v1"
      }, status: :unprocessable_entity
    rescue ArgumentError => e
      render json: {
        success: false,
        error: "Configuration Error: #{e.message}",
        version: "v1"
      }, status: :unprocessable_entity
    rescue => e
      render json: {
        success: false,
        error: "Unexpected error: #{e.message}",
        version: "v1"
      }, status: :internal_server_error
    end
  end

  # GET /api/v1/stock_prices/price/:symbol
  def price
    symbol = params[:symbol]
    
    if symbol.blank?
      return render json: {
        success: false,
        error: "Stock symbol is required",
        version: "v1"
      }, status: :bad_request
    end

    begin
      client = LatestStockPrice.client
      data = client.price(symbol.upcase)
      
      render json: {
        success: true,
        data: data,
        symbol: symbol.upcase,
        message: "Successfully retrieved price for #{symbol.upcase}",
        version: "v1"
      }
    rescue LatestStockPrice::ApiError => e
      render json: {
        success: false,
        error: "API Error: #{e.message}",
        version: "v1"
      }, status: :service_unavailable
    rescue LatestStockPrice::ParseError => e
      render json: {
        success: false,
        error: "Parse Error: #{e.message}",
        version: "v1"
      }, status: :unprocessable_entity
    rescue ArgumentError => e
      render json: {
        success: false,
        error: "Configuration Error: #{e.message}",
        version: "v1"
      }, status: :unprocessable_entity
    rescue => e
      render json: {
        success: false,
        error: "Unexpected error: #{e.message}",
        version: "v1"
      }, status: :internal_server_error
    end
  end

  # POST /api/v1/stock_prices/prices
  def prices
    symbols = params[:symbols]
    
    if symbols.nil? || !symbols.is_a?(Array)
      return render json: {
        success: false,
        error: "Symbols array is required",
        version: "v1"
      }, status: :bad_request
    end

    if symbols.empty?
      return render json: {
        success: false,
        error: "At least one symbol is required",
        version: "v1"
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
        message: "Successfully retrieved prices for #{symbols_upcase.length} symbols",
        version: "v1"
      }
    rescue LatestStockPrice::ApiError => e
      render json: {
        success: false,
        error: "API Error: #{e.message}",
        version: "v1"
      }, status: :service_unavailable
    rescue LatestStockPrice::ParseError => e
      render json: {
        success: false,
        error: "Parse Error: #{e.message}",
        version: "v1"
      }, status: :unprocessable_entity
    rescue ArgumentError => e
      render json: {
        success: false,
        error: "Configuration Error: #{e.message}",
        version: "v1"
      }, status: :unprocessable_entity
    rescue => e
      render json: {
        success: false,
        error: "Unexpected error: #{e.message}",
        version: "v1"
      }, status: :internal_server_error
    end
  end

  # GET /api/v1/stock_prices/all
  def all
    begin
      client = LatestStockPrice.client
      data = client.price_all
      
      render json: {
        success: true,
        data: data,
        count: data.is_a?(Array) ? data.length : 0,
        message: "Successfully retrieved all stock prices",
        version: "v1"
      }
    rescue LatestStockPrice::ApiError => e
      render json: {
        success: false,
        error: "API Error: #{e.message}",
        version: "v1"
      }, status: :service_unavailable
    rescue LatestStockPrice::ParseError => e
      render json: {
        success: false,
        error: "Parse Error: #{e.message}",
        version: "v1"
      }, status: :unprocessable_entity
    rescue ArgumentError => e
      render json: {
        success: false,
        error: "Configuration Error: #{e.message}",
        version: "v1"
      }, status: :unprocessable_entity
    rescue => e
      render json: {
        success: false,
        error: "Unexpected error: #{e.message}",
        version: "v1"
      }, status: :internal_server_error
    end
  end

  # GET /api/v1/stock_prices/portfolio/:user_id
  # GET /api/v1/stock_prices/portfolio
  def portfolio
    user_id = params[:user_id] || current_user.id
    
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
        message: "No stock portfolio found for this user",
        version: "v1"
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
        message: "Successfully retrieved portfolio prices for #{user_stock_symbols.length} stocks",
        version: "v1"
      }
    rescue LatestStockPrice::ApiError => e
      render json: {
        success: false,
        error: "API Error: #{e.message}",
        version: "v1"
      }, status: :service_unavailable
    rescue LatestStockPrice::ParseError => e
      render json: {
        success: false,
        error: "Parse Error: #{e.message}",
        version: "v1"
      }, status: :unprocessable_entity
    rescue ArgumentError => e
      render json: {
        success: false,
        error: "Configuration Error: #{e.message}",
        version: "v1"
      }, status: :unprocessable_entity
    rescue => e
      render json: {
        success: false,
        error: "Unexpected error: #{e.message}",
        version: "v1"
      }, status: :internal_server_error
    end
  end

  # GET /api/v1/stock_prices/watchlist
  def watchlist
    stock_symbols = Stock.pluck(:symbol)
    
    if stock_symbols.empty?
      return render json: {
        success: true,
        data: [],
        symbols: [],
        count: 0,
        message: "No stocks found in system watchlist",
        version: "v1"
      }
    end

    begin
      client = LatestStockPrice.client
      data = client.prices(stock_symbols)
      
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
        message: "Successfully retrieved watchlist prices for #{stock_symbols.length} stocks",
        version: "v1"
      }
    rescue LatestStockPrice::ApiError => e
      render json: {
        success: false,
        error: "API Error: #{e.message}",
        version: "v1"
      }, status: :service_unavailable
    rescue LatestStockPrice::ParseError => e
      render json: {
        success: false,
        error: "Parse Error: #{e.message}",
        version: "v1"
      }, status: :unprocessable_entity
    rescue ArgumentError => e
      render json: {
        success: false,
        error: "Configuration Error: #{e.message}",
        version: "v1"
      }, status: :unprocessable_entity
    rescue => e
      render json: {
        success: false,
        error: "Unexpected error: #{e.message}",
        version: "v1"
      }, status: :internal_server_error
    end
  end

  private

  def stock_price_params
    params.permit(:symbol, :user_id, symbols: [])
  end
end