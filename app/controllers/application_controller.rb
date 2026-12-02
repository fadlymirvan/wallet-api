class ApplicationController < ActionController::API
  before_action :authenticate_user!

  rescue_from ActionController::RecordNotFound do |e|
    render json: { error: e.message }, status: :not_found
  end

  rescue_from ActiveRecord::RecordInvalid do |e|
    render json: { errors: e.record.errors.full_messages }, status: :unprocessable_content
  end

  rescue_from ActionController::ParameterMissing do |e|
    render json: { error: e.message }, status: :bad_request
  end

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
