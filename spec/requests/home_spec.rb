require "rails_helper"

RSpec.describe "Home", type: :request do
  describe "GET /" do
    it "links to the demo profile for signed-out visitors" do
      get root_path

      expect(response).to have_http_status(:ok)
      expect(response.body).to include('href="/profile/demo-admin"')
    end

    it "still links to the demo profile when signed in" do
      user = User.create!(email: "client@example.com", password: "password123",
                          display_name: "Test Client", reviewable: false)
      sign_in user

      get root_path

      expect(response.body).to include('href="/profile/demo-admin"')
    end
  end
end
