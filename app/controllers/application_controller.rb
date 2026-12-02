class ApplicationController < ActionController::API
  before_action :authenticate_user!

  private

  attr_reader :current_user, :current_session

  def authenticate_user!
    token = bearer_token
    @current_session = token.present? ? Session.active.includes(:user).find_by(token: token) : nil
    @current_user = @current_session&.user

    render json: { error: "Unauthorized" }, status: :unauthorized unless @current_user

  end

  def bearer_token
    header = request.headers["Authorization"].to_s
    return nil unless header.start_with?("Bearer ")

    header.delete_prefix("Bearer ").strip.presence
  end
end
