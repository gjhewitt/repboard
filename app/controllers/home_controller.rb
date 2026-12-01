class HomeController < ApplicationController
  skip_after_action :verify_authorized, only: :index # Public landing page

  def index
  end
end
