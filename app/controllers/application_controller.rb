class ApplicationController < ActionController::Base
  include Pundit::Authorization

  before_action :configure_permitted_parameters, if: :devise_controller?

  after_action :verify_authorized, unless: :devise_controller?

  rescue_from Pundit::NotAuthorizedError, with: :user_not_authorized

  private

  def user_not_authorized
    redirect_back_or_to root_path, alert: "You're not allowed to do that."
  end

  def configure_permitted_parameters
    devise_parameter_sanitizer.permit(:sign_up, keys: [ :display_name, :reviewable, :bio, :avatar_url ])
    devise_parameter_sanitizer.permit(:account_update, keys: [ :display_name, :bio, :avatar_url ])
  end
end
