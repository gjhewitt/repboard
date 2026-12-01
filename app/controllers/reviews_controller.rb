class ReviewsController < ApplicationController
  before_action :authenticate_user!, only: [ :create, :destroy ]

  def create
    authorize Review
    service = CreateReview.new(**review_params.to_h.symbolize_keys, reviewer: current_user)

    if service.call
      redirect_to profile_path(service.review.reviewee.slug), notice: "Review submitted successfully."
    else
      reviewee = User.find(review_params[:reviewee_id])
      redirect_to profile_path(reviewee.slug), alert: service.error
    end
  end

  def destroy
    review = Review.find(params[:id])
    authorize review

    review.destroy
    redirect_to profile_path(review.reviewee.slug), notice: "Review deleted."
  end

  private

  def review_params
    params.require(:review).permit(:body, :stars, :reviewee_id)
  end
end
