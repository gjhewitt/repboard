class FlagsController < ApplicationController
  before_action :authenticate_user!
  before_action :set_review
  skip_after_action :verify_authorized # Ownership is the scoped lookup in set_review (404 for anyone else)

  def create
    if @review.flag(flag_params[:reason])
      redirect_to dashboard_path, notice: "Review flagged. It stays public with a disputed label."
    else
      redirect_to dashboard_path, alert: @review.errors.full_messages.to_sentence
    end
  end

  def destroy
    if @review.withdraw_flag
      redirect_to dashboard_path, notice: "Flag withdrawn."
    else
      redirect_to dashboard_path, alert: @review.errors.full_messages.to_sentence
    end
  end

  private

  # Looking the review up through current_user is the ownership check:
  # anyone else's review raises RecordNotFound, which Rails turns into a 404.
  def set_review
    @review = current_user.reviews_received.find(params[:review_id])
  end

  def flag_params
    params.expect(flag: [ :reason ])
  end
end
