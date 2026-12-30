require "rails_helper"

RSpec.describe "Devise registration params", type: :request do
  describe "PATCH /users (account update)" do
    let(:client) do
      User.create!(email: "client@example.com", password: "password123",
                   display_name: "Test Client", reviewable: false)
    end

    before { sign_in client }

    it "does not let a client promote themselves to freelancer" do
      patch user_registration_path, params: {
        user: { display_name: "New Name", reviewable: "1", current_password: "password123" }
      }

      client.reload
      expect(client.display_name).to eq("New Name")
      expect(client.reviewable).to be(false)
    end
  end

  describe "GET /users/sign_up" do
    it "makes a new user pick Freelancer or Client" do
      get new_user_registration_path

      choices = response.parsed_body.css("input[name='user[reviewable]']")
      expect(choices.map { |choice| [ choice["id"], choice.key?("required") ] })
        .to eq([ [ "role_freelancer", true ], [ "role_client", true ] ])
    end
  end

  describe "POST /users (sign up)" do
    it "lets a new user choose freelancer at sign up (intentional)" do
      post user_registration_path, params: {
        user: {
          email: "new_freelancer@example.com",
          password: "password123",
          password_confirmation: "password123",
          display_name: "New Freelancer",
          reviewable: "1"
        }
      }

      new_user = User.find_by(email: "new_freelancer@example.com")
      expect(new_user).to be_present
      expect(new_user.reviewable).to be(true)
    end

    def sign_up_with_photo(avatar_url)
      post user_registration_path, params: {
        user: {
          email: "photo@example.com",
          password: "password123",
          password_confirmation: "password123",
          display_name: "Photo Tester",
          avatar_url: avatar_url
        }
      }
    end

    it "cleans up a photo URL sent at sign up" do
      sign_up_with_photo("example.com/me.jpg")

      expect(User.find_by(email: "photo@example.com").avatar_url).to eq("https://example.com/me.jpg")
    end

    it "does not create an account with a bad photo URL" do
      expect { sign_up_with_photo("javascript:alert(1)") }.not_to change(User, :count)

      expect(response).to have_http_status(422)
    end
  end
end
