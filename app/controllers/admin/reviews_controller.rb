module Admin
  class ReviewsController < BaseController
    def index
      authorize [ :admin, Review ]

      # Oldest flag first: whoever has waited longest gets a decision first.
      @reviews = Review.flagged.includes(:reviewer, :reviewee).order(:flagged_at)
    end
  end
end
