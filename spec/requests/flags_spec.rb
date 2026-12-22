require "rails_helper"

RSpec.describe "Flags", type: :request do
  let(:freelancer) do
    User.create!(email: "freelancer@example.com", password: "password123",
                 display_name: "Test Freelancer", reviewable: true)
  end
  let(:other_freelancer) do
    User.create!(email: "other@example.com", password: "password123",
                 display_name: "Other Freelancer", reviewable: true)
  end
  let(:client) do
    User.create!(email: "client@example.com", password: "password123",
                 display_name: "Test Client", reviewable: false)
  end
  let(:review) do
    Review.create!(reviewer: client, reviewee: freelancer, stars: 2,
                   body: "Late and did not communicate.")
  end
  let(:jordan) do
    User.create!(email: "demo@repboard.com", password: "password123",
                 display_name: "Jordan Ellis", reviewable: true)
  end
  let(:jordans_review) do
    Review.create!(reviewer: client, reviewee: jordan, stars: 2,
                   body: "Slow to reply to our quote request.")
  end

  describe "POST /reviews/:review_id/flag" do
    it "lets the reviewee flag with a reason" do
      sign_in freelancer

      post review_flag_path(review), params: { flag: { reason: "spam" } }

      expect(response).to redirect_to(dashboard_path)
      review.reload
      expect(review).to be_flagged
      expect(review.flag_reason).to eq("spam")
      expect(review.flagged_at).to be_present
    end

    it "does not flag without a reason" do
      sign_in freelancer

      post review_flag_path(review), params: { flag: { reason: "" } }

      expect(flash[:alert]).to include("Flag reason can't be blank")
      expect(review.reload).to be_published
    end

    it "does not let another user flag the review" do
      sign_in other_freelancer

      post review_flag_path(review), params: { flag: { reason: "spam" } }

      expect(response).to have_http_status(:not_found)
      expect(review.reload).to be_published
    end

    it "does not flag the same review twice" do
      review.flag("spam")
      sign_in freelancer

      post review_flag_path(review), params: { flag: { reason: "abusive" } }

      expect(flash[:alert]).to include("can't be flagged")
      expect(review.reload.flag_reason).to eq("spam")
    end

    it "requires sign in" do
      post review_flag_path(review), params: { flag: { reason: "spam" } }

      expect(response).to redirect_to(new_user_session_path)
      expect(review.reload).to be_published
    end

    it "refuses the public demo account and changes nothing" do
      sign_in jordan

      expect { post review_flag_path(jordans_review), params: { flag: { reason: "spam" } } }
        .not_to change { jordans_review.reload.slice(:status, :flagged_at) }
      expect(flash[:alert]).to eq("You're not allowed to do that.")
    end
  end

  describe "DELETE /reviews/:review_id/flag" do
    it "returns the review to published and keeps the flag history" do
      review.flag("spam")
      sign_in freelancer

      delete review_flag_path(review)

      expect(response).to redirect_to(dashboard_path)
      review.reload
      expect(review).to be_published
      expect(review.flag_reason).to eq("spam")
      expect(review.flagged_at).to be_present
    end

    it "does not withdraw a review that is not flagged" do
      sign_in freelancer

      delete review_flag_path(review)

      expect(flash[:alert]).to include("Only a flagged review can be withdrawn")
    end

    it "does not let another user withdraw the flag" do
      review.flag("spam")
      sign_in other_freelancer

      delete review_flag_path(review)

      expect(response).to have_http_status(:not_found)
      expect(review.reload).to be_flagged
    end

    it "refuses the public demo account and keeps the flag" do
      jordans_review.flag("not_a_client")
      sign_in jordan

      expect { delete review_flag_path(jordans_review) }
        .not_to change { jordans_review.reload.slice(:status, :flagged_at) }
      expect(flash[:alert]).to eq("You're not allowed to do that.")
    end
  end

  describe "PATCH /reviews/:id/moderate" do
    it "no longer exists" do
      sign_in freelancer

      patch "/reviews/#{review.id}/moderate", params: { status: "hidden" }

      expect(response).to have_http_status(:not_found)
      expect(review.reload).to be_published
    end
  end
end
