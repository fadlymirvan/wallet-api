require "net/http"
require "uri"
require "json"

module LatestStockPrice
  module YahooFinance
    class Client
      BASE_URL = "https://query1.finance.yahoo.com".freeze
      DEFAULT_SYMBOLS = %w[AAPL MSFT GOOGL AMZN NVDA META TSLA].freeze
      USER_AGENT = "Mozilla/5.0".freeze

      def initialize(
        base_url: ENV.fetch("YAHOO_FINANCE_BASE_URL", BASE_URL),
        default_symbols: ENV["STOCK_PRICE_SYMBOLS"]
      )
        @base_url = base_url
        @default_symbols = parse_default_symbols(default_symbols)
      end

      def price(symbol)
        normalized_symbol = normalize_symbol(symbol)
        raise ArgumentError, "symbol is required" if normalized_symbol.empty?

        fetch_quote(normalized_symbol)
      end

      def prices(symbols)
        normalized_symbols = normalize_symbols(symbols)
        raise ArgumentError, "symbols are required" if normalized_symbols.empty?

        normalized_symbols.map { |symbol| fetch_quote(symbol) }
      end

      def price_all(symbols = nil)
        target_symbols = symbols.nil? ? @default_symbols : symbols
        prices(target_symbols)
      end

      private

      def parse_default_symbols(value)
        parsed = normalize_symbols(value)
        parsed.empty? ? DEFAULT_SYMBOLS : parsed
      end

      def normalize_symbol(symbol)
        symbol.to_s.strip.upcase
      end

      def normalize_symbols(symbols)
        Array(symbols)
          .flat_map { |s| s.to_s.split(",") }
          .map { |s| normalize_symbol(s) }
          .reject(&:empty?)
          .uniq
      end

      def fetch_quote(symbol)
        encoded_symbol = URI.encode_uri_component(symbol)
        uri = URI.join(@base_url, "/v8/finance/chart/#{encoded_symbol}")
        uri.query = URI.encode_www_form(interval: "1d", range: "1d")

        request = Net::HTTP::Get.new(uri)
        request["User-Agent"] = USER_AGENT
        request["Accept"] = "application/json"

        response = Net::HTTP.start(
          uri.host,
          uri.port,
          use_ssl: uri.scheme == "https",
          open_timeout: 5,
          read_timeout: 10
        ) do |http|
          http.request(request)
        end

        unless response.is_a?(Net::HTTPSuccess)
          api_error = parse_json_safe(response.body)&.dig(:chart, :error)
          detail = api_error ? "#{api_error[:code]}: #{api_error[:description]}" : response.body
          raise LatestStockPrice::Error, "Yahoo Finance error (HTTP #{response.code}) for #{symbol}: #{detail}"
        end

        payload = parse_json(response.body)
        api_error = payload.dig(:chart, :error)
        if api_error
          raise LatestStockPrice::Error, "Yahoo Finance error for #{symbol}: #{api_error[:code]} - #{api_error[:description]}"
        end

        meta = payload.dig(:chart, :result, 0, :meta)
        if meta.nil? || meta[:regularMarketPrice].nil?
          raise LatestStockPrice::Error, "No price data returned for #{symbol}"
        end

        format_quote(meta)
      rescue StandardError => e
        raise e if e.is_a?(LatestStockPrice::Error)
        raise LatestStockPrice::Error, "HTTP request failed for #{symbol}: #{e.message}"
      end

      def parse_json(body)
        JSON.parse(body, symbolize_names: true)
      rescue JSON::ParserError => e
        raise LatestStockPrice::Error, "Invalid JSON response from Yahoo Finance: #{e.message}"
      end

      def parse_json_safe(body)
        JSON.parse(body, symbolize_names: true)
      rescue JSON::ParserError
        nil
      end

      def format_quote(meta)
        {
          symbol: meta[:symbol],
          name: meta[:longName] || meta[:shortName],
          currency: meta[:currency],
          exchange: meta[:fullExchangeName] || meta[:exchangeName],
          last_price: meta[:regularMarketPrice],
          previous_close: meta[:chartPreviousClose],
          day_high: meta[:regularMarketDayHigh],
          day_low: meta[:regularMarketDayLow],
          volume: meta[:regularMarketVolume],
          market_time: meta[:regularMarketTime]
        }
      end
    end
  end
end
