class ClientDashboardController < ApplicationController
  before_action :authenticate_user!

  def index
    authorize :client_dashboard
    @reviews = current_user.reviews_given.order(created_at: :desc)
  end
end
