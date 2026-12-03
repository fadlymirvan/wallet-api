module LatestStockPrice
  module RapidApi
    class Client
      DEPRECATION_WARNING = "[DEPRECATED] LatestStockPrice::RapidApi::Client cannot be used: API Deprecated".freeze

      def initialize(*_args, **_kwargs)
        warn DEPRECATION_WARNING
      end

      def price(_symbol = nil)
        raise_deprecated!("price")
      end

      def prices(_symbols = nil)
        raise_deprecated!("prices")
      end

      def price_all(*_args)
        raise_deprecated!("price_all")
      end

      private

      def raise_deprecated!(method_name)
        warn DEPRECATION_WARNING
        raise LatestStockPrice::DeprecatedError, "#{DEPRECATION_WARNING} (called ##{method_name})"
      end
    end
  end
end
