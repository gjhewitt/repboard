require "rails_helper"

RSpec.describe Review, type: :model do
  describe ".visible" do
    let(:freelancer) do
      User.create!(email: "freelancer@example.com", password: "password123",
                   display_name: "Test Freelancer", reviewable: true)
    end

    def review_with_status(status)
      client = User.create!(email: "#{status}@example.com", password: "password123",
                            display_name: "#{status.capitalize} Client", reviewable: false)
      Review.create!(reviewer: client, reviewee: freelancer, stars: 4,
                     body: "Solid work and good communication.", status: status)
    end

    it "includes published and flagged reviews and excludes hidden ones" do
      published = review_with_status("published")
      flagged = review_with_status("flagged")
      review_with_status("hidden")

      expect(Review.visible).to contain_exactly(published, flagged)
    end
  end
end
