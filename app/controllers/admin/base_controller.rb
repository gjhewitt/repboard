module Admin
  # Every admin page needs a signed-in user. Who counts as an admin is
  # Admin::ReviewPolicy's call, checked in each action.
  class BaseController < ApplicationController
    before_action :authenticate_user!
  end
end
