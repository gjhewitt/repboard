class ReviewPolicy < ApplicationPolicy
  # Who may write a review. The model also validates this, so the console
  # and rake tasks are covered; the policy stops the request at the door.
  def create?
    !user.reviewable?
  end

  def destroy?
    record.reviewer == user
  end
end
