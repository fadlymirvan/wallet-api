require "bigdecimal"

class StockTrader
  class TradeError < StandardError; end

  class InvalidQuantityError < TradeError; end

  class InsufficientSharesError < TradeError; end

  class << self
    def buy(user:, stock:, quantity:, idempotency_key: nil, price_client: LatestStockPrice)
      qty = parse_positive_quantity!(quantity)
      key = normalize_key(idempotency_key)

      quote = price_client.price(stock.symbol)
      unit_price = parse_unit_price!(quote)
      total_amount = compute_total_amount!(unit_price, qty)

      ActiveRecord::Base.transaction do
        if key.present?
          existing = WalletTransaction.find_by(idempotency_key: key)
          if existing.present?
            holding = StockHolding.find_by(user_id: user.id, stock_id: stock.id)
            return build_result(transaction: existing, holding: holding, quote: quote, quantity: qty, unit_price: unit_price, total_amount: existing.amount)
          end
        end

        lock_wallets!(user.wallet, stock.wallet)

        tx = Transfer.create!(
          source_wallet: user.wallet,
          target_wallet: stock.wallet,
          amount: total_amount,
          description: "Buy #{qty.to_s('F')} #{stock.symbol} @ #{unit_price.to_s('F')}",
          idempotency_key: key
        )

        holding = StockHolding.lock.find_by(user_id: user.id, stock_id: stock.id)
        if holding
          holding.quantity += qty
          holding.save!
        else
          holding = StockHolding.create!(user: user, stock: stock, quantity: qty)
        end

        build_result(transaction: tx, holding: holding, quote: quote, quantity: qty, unit_price: unit_price, total_amount: total_amount)
      end
    end

    def sell(user:, stock:, quantity:, idempotency_key: nil, price_client: LatestStockPrice)
      qty = parse_positive_quantity!(quantity)
      key = normalize_key(idempotency_key)

      quote = price_client.price(stock.symbol)
      unit_price = parse_unit_price!(quote)
      total_amount = compute_total_amount!(unit_price, qty)

      ActiveRecord::Base.transaction do
        if key.present?
          existing = WalletTransaction.find_by(idempotency_key: key)
          if existing.present?
            holding = StockHolding.find_by(user_id: user.id, stock_id: stock.id)
            return build_result(transaction: existing, holding: holding, quote: quote, quantity: qty, unit_price: unit_price, total_amount: existing.amount)
          end
        end

        lock_wallets!(user.wallet, stock.wallet)

        holding = StockHolding.lock.find_by(user_id: user.id, stock_id: stock.id)
        if holding.nil? || holding.quantity < qty
          raise InsufficientSharesError, "Insufficient shares of #{stock.symbol} to sell"
        end

        holding.quantity -= qty
        holding.save!

        tx = Transfer.create!(
          source_wallet: stock.wallet,
          target_wallet: user.wallet,
          amount: total_amount,
          description: "Sell #{qty.to_s('F')} #{stock.symbol} @ #{unit_price.to_s('F')}",
          idempotency_key: key
        )

        build_result(transaction: tx, holding: holding, quote: quote, quantity: qty, unit_price: unit_price, total_amount: total_amount)
      end
    end

    private

    def parse_positive_quantity!(raw_quantity)
      raise InvalidQuantityError, "Quantity is required" if raw_quantity.blank?

      qty = BigDecimal(raw_quantity.to_s)
      raise InvalidQuantityError, "Quantity must be greater than 0" unless qty > 0

      qty
    rescue ArgumentError
      raise InvalidQuantityError, "Quantity must be a valid number"
    end

    def parse_unit_price!(quote)
      raw_price = quote[:last_price]
      raise TradeError, "Live price unavailable for stock" if raw_price.blank?

      price = BigDecimal(raw_price.to_s)
      raise TradeError, "Invalid live stock price" unless price > 0

      price
    rescue ArgumentError
      raise TradeError, "Invalid live stock price"
    end

    def compute_total_amount!(unit_price, qty)
      total = (unit_price * qty).round(2)
      raise TradeError, "Trade total must be at least 0.01" unless total > 0

      total
    end

    def normalize_key(idempotency_key)
      idempotency_key&.to_s&.strip.presence
    end

    def lock_wallets!(*wallets)
      Wallet.where(id: wallets.map(&:id).compact.uniq.sort).order(:id).lock.load
    end

    def build_result(transaction:, holding:, quote:, quantity:, unit_price:, total_amount:)
      {
        transaction: transaction,
        holding: holding,
        quote: quote,
        quantity: quantity,
        unit_price: unit_price,
        total_amount: total_amount
      }
    end
  end
end
