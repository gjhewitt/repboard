require "rails_helper"

RSpec.describe ClientDashboardPolicy, type: :policy do
  permissions :index? do
    it "lets a client in" do
      expect(described_class).to permit(User.new(reviewable: false), :client_dashboard)
    end

    it "keeps a freelancer out" do
      expect(described_class).not_to permit(User.new(reviewable: true), :client_dashboard)
    end
  end
end
