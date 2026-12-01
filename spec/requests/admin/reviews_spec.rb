require "rails_helper"

RSpec.describe "Admin::Reviews", type: :request do
  let(:admin) do
    User.create!(email: "admin@example.com", password: "password123",
                 display_name: "Site Admin", reviewable: false, admin: true)
  end
  let(:freelancer) do
    User.create!(email: "freelancer@example.com", password: "password123",
                 display_name: "Test Freelancer", reviewable: true)
  end

  def review_from(name, status: "published", flagged_at: nil)
    client = User.create!(email: "#{name}@example.com", password: "password123",
                          display_name: "#{name.capitalize} Client", reviewable: false)
    Review.create!(reviewer: client, reviewee: freelancer, stars: 2,
                   body: "Review written by #{name}.", status: status,
                   flag_reason: ("spam" if status == "flagged"), flagged_at: flagged_at)
  end

  describe "GET /admin/reviews" do
    it "lists only flagged reviews, oldest flag first, with the reason" do
      review_from("newer", status: "flagged", flagged_at: 1.hour.ago)
      review_from("older", status: "flagged", flagged_at: 2.days.ago)
      review_from("quiet")
      sign_in admin

      get admin_reviews_path

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Spam")
      expect(response.body).not_to include("Review written by quiet.")
      expect(response.body.index("Review written by older."))
        .to be < response.body.index("Review written by newer.")
    end

    it "refuses a signed-in user who is not an admin" do
      sign_in freelancer

      get admin_reviews_path

      expect(response).to redirect_to(root_path)
      expect(flash[:alert]).to eq("You're not allowed to do that.")
    end

    it "sends a signed-out visitor to sign in" do
      get admin_reviews_path

      expect(response).to redirect_to(new_user_session_path)
    end
  end
end
