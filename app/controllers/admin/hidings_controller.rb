module Admin
  # The admin's final "hide" decision on a flagged review.
  class HidingsController < BaseController
    def create
      review = Review.find(params[:review_id])
      authorize [ :admin, review ], :hide?

      if review.hide
        redirect_to admin_reviews_path, notice: "Review hidden. It no longer shows or counts in ratings."
      else
        redirect_to admin_reviews_path, alert: review.errors.full_messages.to_sentence
      end
    end
  end
end
