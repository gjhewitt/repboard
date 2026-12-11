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
  describe "validations" do
    let(:freelancer) do
      User.create!(email: "freelancer@example.com", password: "password123",
                   display_name: "Test Freelancer", reviewable: true)
    end
    let(:client) do
      User.create!(email: "client@example.com", password: "password123",
                   display_name: "Test Client", reviewable: false)
    end

    subject(:review) do
      Review.new(reviewer: client, reviewee: freelancer, stars: 4,
                 body: "Solid work and good communication.")
    end

    it "is valid when a client reviews a freelancer" do
      expect(review).to be_valid
    end

    it { is_expected.to validate_presence_of(:stars) }

        it { is_expected.to validate_inclusion_of(:stars).in_range(1..5) }
    it { is_expected.to validate_presence_of(:body) }
    it { is_expected.to validate_length_of(:body).is_at_least(10).is_at_most(1000) }
    it do
      is_expected.to validate_uniqueness_of(:reviewer_id)
        .scoped_to(:reviewee_id)
        .with_message("you have already reviewed this freelancer")
    end

    it "rejects a freelancer as the reviewer" do
      review.reviewer = User.create!(email: "other_freelancer@example.com", password: "password123",
                                     display_name: "Other Freelancer", reviewable: true)

      expect(review).not_to be_valid
      expect(review.errors[:base]).to include("Only clients can leave reviews")
    end

    it "rejects a client as the reviewee" do
      review.reviewee = User.create!(email: "other_client@example.com", password: "password123",
                                     display_name: "Other Client", reviewable: false)

      expect(review).not_to be_valid
      expect(review.errors[:base]).to include("You can only review freelancer accounts")
    end
  end

  describe ".visible" do
    let(:freelancer) do
      User.create!(email: "freelancer@example.com", password: "password123",
                   display_name: "Test Freelancer", reviewable: true)
    end

    def review_with_status(status)
      client = User.create!(email: "#{status}@example.com", password: "password123",
                            display_name: "#{status.capitalize} Client", reviewable: false)
      Review.create!(reviewer: client, reviewee: freelancer, stars: 4,
                     body: "Solid work and good communication.", status: status,
                     flag_reason: ("spam" if status == "flagged"))
    end

    it "includes published and flagged reviews and excludes hidden ones" do
      published = review_with_status("published")
      flagged = review_with_status("flagged")
      review_with_status("hidden")

      expect(Review.visible).to contain_exactly(published, flagged)
    end
  end

  describe "flagging" do
    let(:freelancer) do
      User.create!(email: "freelancer@example.com", password: "password123",
                   display_name: "Test Freelancer", reviewable: true)
    end
    let(:client) do
      User.create!(email: "client@example.com", password: "password123",
                   display_name: "Test Client", reviewable: false)
    end
    let(:review) do
      Review.create!(reviewer: client, reviewee: freelancer, stars: 2,
                     body: "Late and did not communicate.")
    end

    it "requires a flag reason when flagged" do
      review.status = :flagged

      expect(review).not_to be_valid
      expect(review.errors[:flag_reason]).to include("can't be blank")
    end

    it "flags a published review with a reason and records when" do
      expect(review.flag("spam")).to be(true)

      review.reload
      expect(review).to be_flagged
      expect(review.flag_reason).to eq("spam")
      expect(review.flagged_at).to be_present
    end

    it "does not flag without a reason" do
      expect(review.flag("")).to be(false)
      expect(review.reload).to be_published
    end

    it "cannot flag a review that is already flagged" do
      review.flag("spam")

      expect(review).not_to be_flaggable
      expect(review.flag("abusive")).to be(false)
      expect(review.reload.flag_reason).to eq("spam")
    end

    it "cannot flag a hidden review" do
      review.update!(status: :hidden)

      expect(review).not_to be_flaggable
    end

    it "withdraws back to published and keeps the flag history" do
      review.flag("spam")

      expect(review.withdraw_flag).to be(true)
      review.reload
      expect(review).to be_published
      expect(review.flag_reason).to eq("spam")
      expect(review.flagged_at).to be_present
    end

    it "cannot flag again after withdrawing" do
      review.flag("spam")
      review.withdraw_flag

      expect(review).not_to be_flaggable
      expect(review.flag("spam")).to be(false)
    end

    it "cannot withdraw a review that is not flagged" do
      expect(review).not_to be_withdrawable
      expect(review.withdraw_flag).to be(false)
    end
  end

  describe "admin decisions" do
    let(:freelancer) do
      User.create!(email: "freelancer@example.com", password: "password123",
                   display_name: "Test Freelancer", reviewable: true)
    end
    let(:client) do
      User.create!(email: "client@example.com", password: "password123",
                   display_name: "Test Client", reviewable: false)
    end
    let(:review) do
      Review.create!(reviewer: client, reviewee: freelancer, stars: 2,
                     body: "Late and did not communicate.")
    end

    it "hides a flagged review" do
      review.flag("spam")

      expect(review.hide).to be(true)
      expect(review.reload).to be_hidden
    end

    it "does not hide a published review" do
      expect(review.hide).to be(false)
      expect(review.errors[:base]).to include("Only a flagged review can be hidden")
      expect(review.reload).to be_published
    end

    it "restores a flagged review and it can never be flagged again" do
      review.flag("spam")

      expect(review.restore_from_flag).to be(true)
      review.reload
      expect(review).to be_published
      expect(review.flagged_at).to be_present
      expect(review).not_to be_flaggable
      expect(review.flag("spam")).to be(false)
    end

    it "does not restore a review that is not flagged" do
      expect(review.restore_from_flag).to be(false)

      review.flag("spam")
      review.hide

      expect(review.restore_from_flag).to be(false)
      expect(review.reload).to be_hidden
    end
  end
end
