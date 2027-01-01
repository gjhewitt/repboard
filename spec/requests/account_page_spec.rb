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

    it "shows your name and email on the key card" do
      sign_in freelancer

      get edit_user_registration_path

      expect(key_card&.text).to include("Test Freelancer", "freelancer@example.com")
    end
  end

  describe "PUT /users" do
    before { sign_in freelancer }

    it "stays on Account and says it worked" do
      put user_registration_path, params: { user: { email: "new@example.com", current_password: "password123" } }

      expect(response).to redirect_to(edit_user_registration_path)
      follow_redirect!
      expect(key_card&.text).to include("new@example.com")
      expect(response.body).to include("Your account has been updated successfully.")
    end

    it "keeps the saved email on the key card after a failed save" do
      put user_registration_path, params: { user: { email: "typo@example.com", current_password: "wrong" } }

      expect(response).to have_http_status(422)
      expect(key_card&.text).to include("freelancer@example.com")
      expect(key_card&.text).not_to include("typo@example.com")
    end

    it "uses the box's name when the new passwords don't match" do
      put user_registration_path, params: { user: { password: "newpass123", password_confirmation: "different", current_password: "password123" } }

      expect(response.parsed_body.at_css("main [role='alert']").text).to include("Password again doesn't match Password")
      expect(response.parsed_body.at_css("label[for='user_password_confirmation']").text.squish).to eq("New password again")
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

  def key_card
    response.parsed_body.at_css(".key-card")
  end

  def autofocused_ids
    response.parsed_body.css("[autofocus]").map { |box| box["id"] }
  end
end
