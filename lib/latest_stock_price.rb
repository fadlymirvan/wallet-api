require_relative "latest_stock_price/yahoo_finance/client"
require_relative "latest_stock_price/rapid_api/client"

module LatestStockPrice
  VERSION = "0.1.0"
  DEFAULT_PROVIDER = "yahoo_finance".freeze

  class Error < StandardError; end

  class DeprecatedError < Error; end

  class << self
    def client(provider: ENV.fetch("STOCK_PRICE_PROVIDER", DEFAULT_PROVIDER), **options)
      case provider.to_s.strip.downcase
      when "yahoo_finance"
        YahooFinance::Client.new(**options)
      when "rapid_api"
        # Deprecated, use as reference
        RapidApi::Client.new(**options)
      else
        raise ArgumentError, "Unknown stock price provider: #{provider.inspect}"
      end
    end

    def price(symbol)
      client.price(symbol)
    end

    def prices(symbols)
      client.prices(symbols)
    end

    def price_all(*args)
      client.price_all(*args)
    end
  end
end
