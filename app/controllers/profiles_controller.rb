class ProfilesController < ApplicationController
  skip_after_action :verify_authorized, only: :show # Public page; visible reviews come from User#public_reviews

  def show
    @freelancer = User.freelancers.find_by(slug: params[:slug])

    if @freelancer.nil?
      redirect_to root_path, alert: "Profile not found."
    else
      @reviews = @freelancer.public_reviews.includes(:reviewer).recent.load
      @new_review = Review.new(reviewee: @freelancer)
    end
  end
end
