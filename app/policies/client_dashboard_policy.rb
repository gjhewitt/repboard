class ClientDashboardPolicy < ApplicationPolicy
  def index?
    !user.reviewable?
  end
end
