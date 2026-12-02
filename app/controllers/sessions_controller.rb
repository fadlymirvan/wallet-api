class SessionsController < ApplicationController
  skip_before_action :authenticate_user!, only: [ :create ]

  def show
    render json: {
      user: serialize_user(current_user),
      expires_at: current_session.expires_at
    }
  end

  def create
    user = User.authenticate_by(email: params[:email].to_s, password: params[:password].to_s)

    if user
      session = user.sessions.create!
      render json: {
        token: session.token,
        expires_at: session.expires_at,
        user: serialize_user(user)
      }, status: :created
    else
      render json: { error: "Invalid email or password" }, status: :unauthorized
    end
  end

  def destroy
    current_session.destroy!
    head :no_content
  end

  private

  def serialize_user(user)
    {
      id: user.id,
      name: user.name,
      email: user.email,
      wallet_id: user.wallet.id,
      balance: user.balance.to_s("F")
    }
  end
end
