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

    it "refuses a client reviewing a demo freelancer" do
      demo_freelancer = User.create!(email: "demo.freelancer.1@repboard.com", password: "password123",
                                     display_name: "Maya Okonkwo", reviewable: true)
      params = { review: review_params[:review].merge(reviewee_id: demo_freelancer.id) }
      sign_in client

      expect { post reviews_path, params: params }.not_to change(Review, :count)
      expect(flash[:alert]).to eq("You're not allowed to do that.")
    end

    it "refuses a freelancer" do
      other_freelancer = User.create!(email: "other_freelancer@example.com", password: "password123",
                                      display_name: "Other Freelancer", reviewable: true)
      sign_in other_freelancer

      expect { post reviews_path, params: review_params }.not_to change(Review, :count)
      expect(flash[:alert]).to eq("You're not allowed to do that.")
    end

    context "as the public demo client" do
      let(:demo_client) do
        User.create!(email: "client@repboard.com", password: "password123",
                     display_name: "Casey Morgan", reviewable: false)
      end
      let(:demo_freelancer) do
        User.create!(email: "demo.freelancer.1@repboard.com", password: "password123",
                     display_name: "Maya Okonkwo", reviewable: true)
      end

      before { sign_in demo_client }

      it "refuses a review of a real freelancer" do
        expect { post reviews_path, params: review_params }.not_to change(Review, :count)
        expect(flash[:alert]).to eq("You're not allowed to do that.")
      end

      it "refuses a review of a demo freelancer" do
        params = { review: { reviewee_id: demo_freelancer.id, stars: 5, body: "Clean frontend work, on time." } }

        expect { post reviews_path, params: params }.not_to change(Review, :count)
        expect(flash[:alert]).to eq("You're not allowed to do that.")
      end
    end

    context "when the review is rejected" do
      before { sign_in client }

      # No Referer, like a tampered request from curl: falls back to root
      it "redirects with an alert when the reviewee doesn't exist" do
        params = { review: review_params[:review].merge(reviewee_id: 0) }

        expect { post reviews_path, params: params }.not_to change(Review, :count)
        expect(response).to redirect_to(root_path)
        expect(flash[:alert]).to eq("Reviewee must exist")
      end

      it "sends the reviewer back with the error when the reviewee is a client" do
        profile = profile_url(freelancer.slug)
        params = { review: review_params[:review].merge(reviewee_id: other_client.id) }

        post reviews_path, params: params, headers: { "HTTP_REFERER" => profile }

        expect(response).to redirect_to(profile)
        follow_redirect!
        expect(response).to have_http_status(:ok)
        expect(response.body).to include("You can only review freelancer accounts")
      end

      it "redirects with an alert when reviewee_id is missing" do
        params = { review: review_params[:review].except(:reviewee_id) }

        expect { post reviews_path, params: params }.not_to change(Review, :count)
        expect(response).to redirect_to(root_path)
        expect(flash[:alert]).to eq("Reviewee must exist")
      end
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

    it "refuses the public demo client, even for its own review" do
      demo_client = User.create!(email: "client@repboard.com", password: "password123",
                                 display_name: "Casey Morgan", reviewable: false)
      demo_review = Review.create!(reviewer: demo_client, reviewee: freelancer, stars: 4,
                                   body: "Clean frontend work, on time.")
      sign_in demo_client

      expect { delete review_path(demo_review) }.not_to change(Review, :count)
      expect(flash[:alert]).to eq("You're not allowed to do that.")
    end
  end
end
