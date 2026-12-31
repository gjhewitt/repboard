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

  def review_from(name, status: "published", flagged_at: nil, stars: 2)
    client = User.create!(email: "#{name}@example.com", password: "password123",
                          display_name: "#{name.capitalize} Client", reviewable: false)
    Review.create!(reviewer: client, reviewee: freelancer, stars: stars,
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

    it "asks for confirmation on Hide and Restore, since both are final" do
      review_from("disputed", status: "flagged", flagged_at: 1.day.ago)
      sign_in admin

      get admin_reviews_path

      forms = response.parsed_body.css("article form[data-turbo='true'][data-turbo-confirm]")
      expect(forms.size).to eq(2)
    end

    it "describes a review's stars for screen readers" do
      review_from("disputed", status: "flagged", flagged_at: 1.day.ago, stars: 2)
      sign_in admin

      get admin_reviews_path

      stars = response.parsed_body.at_css("[role='img'][aria-label='2 out of 5 stars']")
      expect(stars&.text).to eq("★★☆☆☆")
    end

    it "says whose review Hide and Restore are for" do
      review_from("disputed", status: "flagged", flagged_at: 1.day.ago)
      sign_in admin

      get admin_reviews_path

      labels = response.parsed_body.css("article [type='submit']").map { |button| button["aria-label"] }
      expect(labels).to eq([ "Hide the review from Disputed Client", "Restore the review from Disputed Client" ])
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

  describe "POST /admin/reviews/:review_id/hiding" do
    it "hides a flagged review from the profile and the rating" do
      review_from("kept", stars: 5)
      disputed = review_from("disputed", stars: 1)
      disputed.flag("spam")
      expect(freelancer.average_rating).to eq(3.0)
      sign_in admin

      post admin_review_hiding_path(disputed)

      expect(response).to redirect_to(admin_reviews_path)
      expect(disputed.reload).to be_hidden
      expect(freelancer.average_rating).to eq(5.0)

      get profile_path(freelancer.slug)
      expect(response.body).to include("Review written by kept.")
      expect(response.body).not_to include("Review written by disputed.")
    end

    it "does not let the freelancer hide a review of their own" do
      disputed = review_from("disputed")
      disputed.flag("spam")
      sign_in freelancer

      post admin_review_hiding_path(disputed)

      expect(response).to redirect_to(root_path)
      expect(flash[:alert]).to eq("You're not allowed to do that.")
      expect(disputed.reload).to be_flagged
    end

    it "does not hide a review that was never flagged" do
      review = review_from("quiet")
      sign_in admin

      post admin_review_hiding_path(review)

      expect(flash[:alert]).to include("Only a flagged review can be hidden")
      expect(review.reload).to be_published
    end
  end

  describe "POST /admin/reviews/:review_id/restoration" do
    it "restores a flagged review for good" do
      disputed = review_from("disputed")
      disputed.flag("spam")
      sign_in admin

      post admin_review_restoration_path(disputed)

      expect(response).to redirect_to(admin_reviews_path)
      disputed.reload
      expect(disputed).to be_published
      expect(disputed).not_to be_flaggable
    end

    it "does not let a non-admin restore" do
      disputed = review_from("disputed")
      disputed.flag("spam")
      sign_in freelancer

      post admin_review_restoration_path(disputed)

      expect(flash[:alert]).to eq("You're not allowed to do that.")
      expect(disputed.reload).to be_flagged
    end
  end

  describe "Admin nav link" do
    it "shows for an admin" do
      sign_in admin

      get client_dashboard_path

      expect(response.body).to include(admin_reviews_path)
    end

    it "is hidden from everyone else" do
      sign_in freelancer

      get dashboard_path

      expect(response.body).not_to include(admin_reviews_path)
    end
  end
end
