require "rails_helper"

RSpec.describe DashboardPolicy, type: :policy do
  permissions :index? do
    it "lets a freelancer in" do
      expect(described_class).to permit(User.new(reviewable: true), :dashboard)
    end

    it "keeps a client out" do
      expect(described_class).not_to permit(User.new(reviewable: false), :dashboard)
    end
  end
end
