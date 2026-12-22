class ReviewPolicy < ApplicationPolicy
  # Who may write a review. The model also validates this, so the console
  # and rake tasks are covered; the policy stops the request at the door.
  # The demo passwords are public, so demo accounts can look at everything
  # here but never write, delete or flag a review.
  # Nobody may review a demo profile either: anyone can sign up as a client,
  # and the landing page links to one.
  def create?
    !user.reviewable? && !user.demo? && !record.reviewee&.demo_freelancer?
  end

  # A hidden review is an admin's final decision. Deleting it would free the
  # reviewer to post a fresh, flaggable review and undo the hide.
  def destroy?
    record.reviewer_id == user.id && !record.hidden? && !user.demo?
  end

  # Only the freelancer who received a review may flag it or withdraw the flag.
  # Whether it can still be flagged is Review#flaggable?, not this policy's call.
  def flag?
    record.reviewee_id == user.id && !user.demo?
  end
end
