class RegistrationsController < ApplicationController
  skip_before_action :authenticate_user!, only: [ :create ]

  def create
    user = User.new(registration_params)
    if user.save
      render json: {
        user: {
          id: user.id,
          name: user.name,
          email: user.email,
          wallet_id: user.wallet.id
        }
      }, status: :created
    else
      render json: { errors: user.errors.full_messages }, status: :unprocessable_content
    end
  end

  private

  def registration_params
    params.permit(:name, :email, :password, :password_confirmation)
  end
end
