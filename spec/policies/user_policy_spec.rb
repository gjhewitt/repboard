require "rails_helper"

RSpec.describe UserPolicy, type: :policy do
  let(:user) { User.new(id: 1, email: "someone@example.com") }
  let(:other_user) { User.new(id: 2, email: "other@example.com") }
  let(:demo) { User.new(id: 3, email: "demo@repboard.com") }
  let(:demo_client) { User.new(id: 4, email: "client@repboard.com") }

  permissions :update?, :destroy? do
    it "lets a user change their own account" do
      expect(described_class).to permit(user, user)
    end

    it "does not let a user change someone else's account" do
      expect(described_class).not_to permit(user, other_user)
    end

    it "does not let the demo freelancer change its own account" do
      expect(described_class).not_to permit(demo, demo)
    end

    it "does not let the demo client change its own account" do
      expect(described_class).not_to permit(demo_client, demo_client)
    end

    it "does not let a signed-out visitor change an account" do
      expect(described_class).not_to permit(nil, user)
    end
  end
end
