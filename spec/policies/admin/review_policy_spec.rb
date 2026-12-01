require "rails_helper"

RSpec.describe Admin::ReviewPolicy, type: :policy do
  let(:admin) { User.new(admin: true) }
  let(:client) { User.new(reviewable: false) }
  let(:freelancer) { User.new(reviewable: true) }
  let(:review) { Review.new(status: :flagged) }

  permissions :index?, :hide?, :restore? do
    it "lets an admin moderate" do
      expect(described_class).to permit(admin, review)
    end

    it "does not let a client moderate" do
      expect(described_class).not_to permit(client, review)
    end

    it "does not let a freelancer moderate" do
      expect(described_class).not_to permit(freelancer, review)
    end

    it "does not let a signed-out visitor moderate" do
      expect(described_class).not_to permit(nil, review)
    end
  end
end
