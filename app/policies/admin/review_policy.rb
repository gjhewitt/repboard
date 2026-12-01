module Admin
  class ReviewPolicy < ApplicationPolicy
    # Only admins moderate. Whether a review can be hidden or restored
    # (it must be flagged) is Review's rule, not this policy's.
    def index?
      admin?
    end

    def hide?
      admin?
    end

    def restore?
      admin?
    end

    private

    # user can be nil if this is ever called for a signed-out visitor.
    def admin?
      user.present? && user.admin?
    end
  end
end
