require "rails_helper"

RSpec.describe "Dashboards", type: :request do
  let(:freelancer) do
    User.create!(email: "freelancer@example.com", password: "password123",
                 display_name: "Test Freelancer", reviewable: true)
  end
  let(:client) do
    User.create!(email: "client@example.com", password: "password123",
                 display_name: "Test Client", reviewable: false)
  end

  describe "GET /dashboard" do
    it "shows a freelancer their dashboard" do
      sign_in freelancer

      get dashboard_path

      expect(response).to have_http_status(:ok)
    end

    it "redirects a client with an alert" do
      sign_in client

      get dashboard_path

      expect(response).to redirect_to(root_path)
      expect(flash[:alert]).to eq("You're not allowed to do that.")
    end
  end

  describe "GET /client-dashboard" do
    it "shows a client their reviews" do
      sign_in client

      get client_dashboard_path

      expect(response).to have_http_status(:ok)
    end

    it "redirects a freelancer with an alert" do
      sign_in freelancer

      get client_dashboard_path

      expect(response).to redirect_to(root_path)
      expect(flash[:alert]).to eq("You're not allowed to do that.")
    end
  end
end
