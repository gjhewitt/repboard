require "rails_helper"

RSpec.describe ReviewPolicy, type: :policy do
  let(:client) { User.new(id: 1, reviewable: false) }
  let(:other_client) { User.new(id: 2, reviewable: false) }
  let(:freelancer) { User.new(id: 3, reviewable: true) }
  let(:review) { Review.new(reviewer: client, reviewee: freelancer) }

  permissions :create? do
    it "lets a client write a review" do
      expect(described_class).to permit(client, Review)
    end

    it "does not let a freelancer write a review" do
      expect(described_class).not_to permit(freelancer, Review)
    end
  end

  permissions :destroy? do
    it "lets the reviewer delete their own review" do
      expect(described_class).to permit(client, review)
    end

    it "does not let another client delete it" do
      expect(described_class).not_to permit(other_client, review)
    end

    it "does not let the freelancer who received it delete it" do
      expect(described_class).not_to permit(freelancer, review)
    end

    it "does not let the reviewer delete a review an admin hid" do
      review.status = :hidden

      expect(described_class).not_to permit(client, review)
    end
  end
end
