class DashboardPolicy < ApplicationPolicy
  def index?
    user.reviewable?
  end
end
