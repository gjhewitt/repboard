require "rails_helper"

RSpec.describe ReviewPolicy, type: :policy do
  let(:client) { User.new(id: 1, reviewable: false) }
  let(:other_client) { User.new(id: 2, reviewable: false) }
  let(:freelancer) { User.new(id: 3, reviewable: true) }
  let(:other_freelancer) { User.new(id: 4, reviewable: true) }
  let(:demo_client) { User.new(id: 5, email: "client@repboard.com", reviewable: false) }
  let(:demo_freelancer) { User.new(id: 6, email: "demo.freelancer.1@repboard.com", reviewable: true) }
  let(:jordan) { User.new(id: 7, email: "demo@repboard.com", reviewable: true) }
  let(:review) { Review.new(reviewer: client, reviewee: freelancer) }

  permissions :create? do
    it "lets a client write a review" do
      expect(described_class).to permit(client, review)
    end

    it "does not let a freelancer write a review" do
      expect(described_class).not_to permit(freelancer, review)
    end

    it "does not let a client review a demo freelancer" do
      expect(described_class).not_to permit(client, Review.new(reviewee: demo_freelancer))
    end

    context "as the public demo client" do
      it "does not let it review a demo freelancer" do
        expect(described_class).not_to permit(demo_client, Review.new(reviewee: demo_freelancer))
      end

      it "does not let it review a real freelancer" do
        expect(described_class).not_to permit(demo_client, Review.new(reviewee: freelancer))
      end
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

    it "does not let the public demo client delete its own review" do
      expect(described_class).not_to permit(demo_client, Review.new(reviewer: demo_client, reviewee: demo_freelancer))
    end
  end

  permissions :flag? do
    it "lets the freelancer who received the review flag it" do
      expect(described_class).to permit(freelancer, review)
    end

    it "does not let another freelancer flag it" do
      expect(described_class).not_to permit(other_freelancer, review)
    end

    it "does not let the client who wrote it flag it" do
      expect(described_class).not_to permit(client, review)
    end

    it "does not let the public demo freelancer flag a review it received" do
      expect(described_class).not_to permit(jordan, Review.new(reviewer: client, reviewee: jordan))
    end
  end
end
