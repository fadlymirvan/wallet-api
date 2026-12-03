class StocksController < ApplicationController
  rescue_from StockTrader::TradeError do |e|
    render json: { error: e.message }, status: :unprocessable_content
  end

  rescue_from LatestStockPrice::Error do |e|
    render json: { error: e.message }, status: :bad_gateway
  end

  rescue_from ArgumentError do |e|
    render json: { error: e.message }, status: :bad_request
  end

  def index
    stocks = Stock.includes(:wallet).order(:symbol)
    render json: { stocks: stocks.map { |s| serialize_stock(s) } }, status: :ok
  end

  def price
    quote = LatestStockPrice.price(params.require(:symbol))
    render json: { quote: quote }, status: :ok
  end

  def prices
    quotes = LatestStockPrice.prices(params.require(:symbols))
    render json: { quotes: quotes }, status: :ok
  end

  def price_all
    quotes = LatestStockPrice.price_all
    render json: { quotes: quotes }, status: :ok
  end

  def holdings
    holdings = current_user.stock_holdings.includes(:stock).where("quantity > 0").order(:id)
    render json: { holdings: holdings.map { |h| serialize_holding(h) } }, status: :ok
  end

  def buy
    stock = find_stock!
    result = StockTrader.buy(
      user: current_user,
      stock: stock,
      quantity: params.require(:quantity),
      idempotency_key: idempotency_key
    )

    render json: serialize_trade_result(result, stock), status: :created
  end

  def sell
    stock = find_stock!
    result = StockTrader.sell(
      user: current_user,
      stock: stock,
      quantity: params.require(:quantity),
      idempotency_key: idempotency_key
    )

    render json: serialize_trade_result(result, stock), status: :created
  end

  private

  def find_stock!
    Stock.find_by!(symbol: params[:symbol].to_s.strip.upcase)
  end

  def idempotency_key
    params[:idempotency_key].presence || request.headers["Idempotency-Key"].presence
  end

  def serialize_stock(stock)
    {
      id: stock.id,
      symbol: stock.symbol,
      name: stock.name,
      wallet_id: stock.wallet.id,
      wallet_balance: stock.wallet.balance.to_s("F")
    }
  end

  def serialize_holding(holding)
    {
      id: holding.id,
      stock_id: holding.stock_id,
      symbol: holding.stock.symbol,
      name: holding.stock.name,
      quantity: holding.quantity.to_s("F")
    }
  end

  def serialize_trade_result(result, stock)
    tx = result[:transaction]
    holding = result[:holding]

    {
      quote: result[:quote],
      quantity: result[:quantity].to_s("F"),
      unit_price: result[:unit_price].to_s("F"),
      total_amount: result[:total_amount].to_s("F"),
      transaction: {
        id: tx.id,
        type: tx.type,
        source_wallet_id: tx.source_wallet_id,
        target_wallet_id: tx.target_wallet_id,
        amount: tx.amount.to_s("F"),
        description: tx.description,
        idempotency_key: tx.idempotency_key,
        created_at: tx.created_at
      },
      holding: holding ? serialize_holding(holding) : nil,
      user_wallet_balance: current_user.wallet.balance.to_s("F"),
      stock_wallet_balance: stock.wallet.balance.to_s("F")
    }
  end
end
