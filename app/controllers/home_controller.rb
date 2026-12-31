class HomeController < ApplicationController
  skip_after_action :verify_authorized, only: :index # Public landing page

  def index
    return unless user_signed_in?

    if current_user.reviewable?
      redirect_to dashboard_path
    else
      redirect_to client_dashboard_path
    end
  end
end
