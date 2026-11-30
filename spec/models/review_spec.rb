# == Schema Information
#
# Table name: reviews
#
#  id          :bigint           not null, primary key
#  body        :text
#  flag_reason :string
#  flagged_at  :datetime
#  stars       :integer
#  status      :string           default("published"), not null
#  created_at  :datetime         not null
#  updated_at  :datetime         not null
#  reviewee_id :bigint           not null
#  reviewer_id :bigint           not null
#
# Indexes
#
#  index_reviews_on_reviewee_id                  (reviewee_id)
#  index_reviews_on_reviewer_id                  (reviewer_id)
#  index_reviews_on_reviewer_id_and_reviewee_id  (reviewer_id,reviewee_id) UNIQUE
#  index_reviews_on_status                       (status)
#
# Foreign Keys
#
#  fk_rails_...  (reviewee_id => users.id)
#  fk_rails_...  (reviewer_id => users.id)
#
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
