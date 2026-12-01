module Admin
  # The admin's final "restore" decision. flagged_at is kept, so the
  # review can never be flagged again.
  class RestorationsController < BaseController
    def create
      review = Review.find(params[:review_id])
      authorize [ :admin, review ], :restore?

      if review.restore_from_flag
        redirect_to admin_reviews_path, notice: "Review restored. It can't be flagged again."
      else
        redirect_to admin_reviews_path, alert: review.errors.full_messages.to_sentence
      end
    end
  end
end
