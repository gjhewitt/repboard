require "rails_helper"

RSpec.describe User, type: :model do
  describe "public rating stats" do
    let(:freelancer) do
      User.create!(email: "freelancer@example.com", password: "password123",
                   display_name: "Test Freelancer", reviewable: true)
    end

    def review_with(stars:, status:)
      client = User.create!(email: "#{status}@example.com", password: "password123",
                            display_name: "#{status.capitalize} Client", reviewable: false)
      Review.create!(reviewer: client, reviewee: freelancer, stars: stars,
                     body: "Solid work and good communication.", status: status)
    end

    # Star values are picked so each wrong rule gives a different average:
    # published only = 5.0, all three = 2.7, published + flagged = 3.0
    before do
      review_with(stars: 5, status: "published")
      review_with(stars: 1, status: "flagged")
      review_with(stars: 2, status: "hidden")
    end

    it "counts published and flagged reviews, not hidden ones" do
      expect(freelancer.review_count).to eq(2)
    end

    it "averages published and flagged reviews, not hidden ones" do
      expect(freelancer.average_rating).to eq(3.0)
    end
  end
end
