class ReviewsController < ApplicationController
  before_action :authenticate_user!, only: [ :create, :destroy ]

  def create
    authorize Review.new(reviewee_id: review_params[:reviewee_id])
    service = CreateReview.new(
      reviewer: current_user,
      reviewee_id: review_params[:reviewee_id],
      body: review_params[:body],
      stars: review_params[:stars]
    )

    if service.call
      redirect_to profile_path(service.review.reviewee.slug), notice: "Review submitted successfully."
    else
      redirect_back_or_to root_path, alert: service.error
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
