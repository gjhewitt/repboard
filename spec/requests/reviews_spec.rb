require "rails_helper"

RSpec.describe "Reviews", type: :request do
  let(:freelancer) do
    User.create!(email: "freelancer@example.com", password: "password123",
                 display_name: "Test Freelancer", reviewable: true)
  end
  let(:client) do
    User.create!(email: "client@example.com", password: "password123",
                 display_name: "Test Client", reviewable: false)
  end
  let(:other_client) do
    User.create!(email: "other@example.com", password: "password123",
                 display_name: "Other Client", reviewable: false)
  end
  let(:review_params) do
    { review: { reviewee_id: freelancer.id, stars: 5, body: "Great work, delivered on time." } }
  end

  describe "POST /reviews" do
    it "lets a client leave a review" do
      sign_in client

      expect { post reviews_path, params: review_params }.to change(Review, :count).by(1)
    end

    it "refuses a freelancer" do
      other_freelancer = User.create!(email: "other_freelancer@example.com", password: "password123",
                                      display_name: "Other Freelancer", reviewable: true)
      sign_in other_freelancer

      expect { post reviews_path, params: review_params }.not_to change(Review, :count)
      expect(flash[:alert]).to eq("You're not allowed to do that.")
    end
  end

  describe "DELETE /reviews/:id" do
    let!(:review) do
      Review.create!(reviewer: client, reviewee: freelancer, stars: 4,
                     body: "Solid work and good communication.")
    end

    it "lets the reviewer delete their review" do
      sign_in client

      expect { delete review_path(review) }.to change(Review, :count).by(-1)
    end

    it "refuses another client" do
      sign_in other_client

      expect { delete review_path(review) }.not_to change(Review, :count)
      expect(flash[:alert]).to eq("You're not allowed to do that.")
    end
  end
end
