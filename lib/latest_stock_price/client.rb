require 'net/http'
require 'json'
require 'uri'

module LatestStockPrice
  class Client
    BASE_URL = 'https://latest-stock-price.p.rapidapi.com'
    
    def initialize(api_key = nil)
      @api_key = api_key || ENV['RAPIDAPI_KEY']
      raise ArgumentError, 'RapidAPI key is required' unless @api_key
    end

    # Get all available stock equities
    def equity_all
      path = "/equities"
      response = make_request(path)
      parse_response(response)
    end

    # Get price for a single stock symbol
    def price(symbol)
      path = "/any"
      params = { Identifier: symbol }
      response = make_request(path, params)
      parse_response(response)
    end

    # Get prices for multiple stock symbols
    def prices(symbols_array)
      path = "/any"
      params = { Identifier: symbols_array.join(',') }
      response = make_request(path, params)
      parse_response(response)
    end

    # Get all available stock prices
    def price_all
      path = "/any"
      response = make_request(path)
      parse_response(response)
    end

    private

    def make_request(path, params = {})
      uri = URI("#{BASE_URL}#{path}")
      uri.query = URI.encode_www_form(params) unless params.empty?
      
      http = Net::HTTP.new(uri.host, uri.port)
      http.use_ssl = true
      
      request = Net::HTTP::Get.new(uri)
      request['X-RapidAPI-Key'] = @api_key
      request['X-RapidAPI-Host'] = 'latest-stock-price.p.rapidapi.com'
      
      response = http.request(request)
      
      case response
      when Net::HTTPSuccess
        response
      else
        raise ApiError, "API request failed: #{response.code} - #{response.message}"
      end
    end

    def parse_response(response)
      JSON.parse(response.body)
    rescue JSON::ParserError => e
      raise ParseError, "Failed to parse API response: #{e.message}"
    end
  end

  class ApiError < StandardError; end
  class ParseError < StandardError; end
end