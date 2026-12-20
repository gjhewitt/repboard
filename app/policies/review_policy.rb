class ReviewPolicy < ApplicationPolicy
  # Who may write a review. The model also validates this, so the console
  # and rake tasks are covered; the policy stops the request at the door.
  # The demo client's password is public, so it may only review demo
  # freelancers, never a real person's profile.
  def create?
    return false if user.reviewable?
    return true unless user.demo?

    record.is_a?(Review) && record.reviewee&.demo_freelancer?
  end

  # A hidden review is an admin's final decision. Deleting it would free the
  # reviewer to post a fresh, flaggable review and undo the hide.
  def destroy?
    record.reviewer_id == user.id && !record.hidden?
  end
end
