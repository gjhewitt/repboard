class ReviewPolicy < ApplicationPolicy
  # Who may write a review. The model also validates this, so the console
  # and rake tasks are covered; the policy stops the request at the door.
  def create?
    !user.reviewable?
  end

  # A hidden review is an admin's final decision. Deleting it would free the
  # reviewer to post a fresh, flaggable review and undo the hide.
  def destroy?
    record.reviewer_id == user.id && !record.hidden?
  end
end
