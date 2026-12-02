class WalletTransactionsController < ApplicationController
  def index
    wallet = Wallet.find(params[:wallet_id])
    transactions = wallet.transactions

    render json: {
      wallet_id: wallet.id,
      balance: wallet.balance.to_s("F"),
      transactions: transactions.map { |tx| serialize_transaction(tx) }
    }
  end

  def credit
    target_wallet = Wallet.find(params.require(:target_wallet_id))

    tx = Ledger.deposit(
      wallet: target_wallet,
      amount: params[:amount],
      description: params[:description],
      idempotency_key: idempotency_key
    )

    render json: {
      transaction: serialize_transaction(tx),
      target_wallet_balance: target_wallet.balance.to_s("F")
    }, status: :created
  end

  def debit
    source_wallet = Wallet.find(params.require(:source_wallet_id))
    return unless authorize_spending_wallet!(source_wallet)

    tx = Ledger.withdraw(
      wallet: source_wallet,
      amount: params[:amount],
      description: params[:description],
      idempotency_key: idempotency_key
    )

    render json: {
      transaction: serialize_transaction(tx),
      source_wallet_balance: source_wallet.balance.to_s("F")
    }, status: :created
  end

  def transfer
    source_wallet = Wallet.find(params.require(:source_wallet_id))
    return unless authorize_spending_wallet!(source_wallet)

    target_wallet = Wallet.find(params.require(:target_wallet_id))

    tx = Ledger.transfer(
      source_wallet: source_wallet,
      target_wallet: target_wallet,
      amount: params[:amount],
      description: params[:description],
      idempotency_key: idempotency_key
    )

    render json: {
      transaction: serialize_transaction(tx),
      source_wallet_balance: source_wallet.balance.to_s("F"),
      target_wallet_balance: target_wallet.balance.to_s("F")
    }, status: :created
  end

  private

  def authorize_spending_wallet!(wallet)
    if wallet.user_wallet? && !wallet.owned_by?(current_user)
      render json: { error: "Forbidden: invalid wallet" }, status: :forbidden
      return false
    end

    true
  end

  def idempotency_key
    params[:idempotency_key].presence || request.headers["Idempotency-Key"].presence
  end

  def serialize_transaction(tx)
    {
      id: tx.id,
      type: tx.type,
      source_wallet_id: tx.source_wallet_id,
      target_wallet_id: tx.target_wallet_id,
      amount: tx.amount.to_s("F"),
      description: tx.description,
      idempotency_key: tx.idempotency_key,
      created_at: tx.created_at
    }
  end
end