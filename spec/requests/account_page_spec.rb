require "rails_helper"

RSpec.describe "Account page", type: :request do
  let(:freelancer) do
    User.create!(email: "freelancer@example.com", password: "password123",
                 display_name: "Test Freelancer", reviewable: true)
  end
  let(:client) do
    User.create!(email: "client@example.com", password: "password123",
                 display_name: "Test Client", reviewable: false)
  end

  describe "the Account link in the navbar" do
    it "shows for a signed-in freelancer" do
      sign_in freelancer

      get dashboard_path

      expect(response.body).to include('href="/users/edit"')
    end

    it "shows for a signed-in client" do
      sign_in client

      get client_dashboard_path

      expect(response.body).to include('href="/users/edit"')
    end

    it "does not show for a visitor who isn't signed in" do
      get root_path

      expect(response).to have_http_status(:ok)
      expect(response.body).not_to include('href="/users/edit"')
    end
  end

  describe "GET /users/edit" do
    it "shows the new heading" do
      sign_in client

      get edit_user_registration_path

      expect(response.body).to include("Your account")
    end
  end

  it "does not start sign up or Account inside a text box" do
    get new_user_registration_path
    expect(autofocused_ids).to eq([])

    sign_in client
    get edit_user_registration_path
    expect(response).to have_http_status(:ok)
    expect(autofocused_ids).to eq([])
  end

  def autofocused_ids
    response.parsed_body.css("[autofocus]").map { |box| box["id"] }
  end
end
