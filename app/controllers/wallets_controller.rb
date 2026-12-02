class WalletsController < ApplicationController
  def index
    wallets = Wallet.includes(:owner).order(:id)
    render json: { wallets: wallets.map { |w| serialize_wallet(w) } }, status: :ok
  end

  def show
    wallet = Wallet.includes(:owner).find(params[:id])
    render json: { wallet: serialize_wallet(wallet) }, status: :ok
  end

  private

  def serialize_wallet(wallet)
    {
      id: wallet.id,
      owner_type: wallet.owner_type,
      owner_id: wallet.owner_id,
      owner_name: wallet_owner(wallet),
      balance: wallet.balance.to_s("F")
    }
  end

  def wallet_owner(wallet)
    wallet.owner.respond_to?(:symbol) ? wallet.owner.symbol : wallet.owner.name
  end
end