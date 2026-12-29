require "rails_helper"

RSpec.describe "Demo account lock", type: :request do
  let(:demo) do
    User.create!(email: "demo@repboard.com", password: "RepBoardDemo2026",
                 display_name: "Jordan Ellis", reviewable: true)
  end
  let(:freelancer) do
    User.create!(email: "freelancer@example.com", password: "password123",
                 display_name: "Test Freelancer", reviewable: true)
  end

  describe "PUT /users (email and password)" do
    it "does not let the demo account change its email" do
      sign_in demo

      put user_registration_path, params: { user: { email: "attacker@example.com", current_password: "RepBoardDemo2026" } }

      expect(demo.reload.email).to eq("demo@repboard.com")
    end

    it "does not let the demo account change its password" do
      sign_in demo

      put user_registration_path, params: { user: { password: "newpass123", password_confirmation: "newpass123",
                                                    current_password: "RepBoardDemo2026" } }

      expect(demo.reload.valid_password?("RepBoardDemo2026")).to be(true)
    end

    it "still lets a normal user change their email" do
      sign_in freelancer

      put user_registration_path, params: { user: { email: "new@example.com", current_password: "password123" } }

      expect(freelancer.reload.email).to eq("new@example.com")
    end
  end

  describe "DELETE /users (delete my account)" do
    it "does not let the demo account delete itself" do
      sign_in demo

      expect { delete user_registration_path }.not_to change(User, :count)
    end

    it "still lets a normal user delete their account" do
      sign_in freelancer

      expect { delete user_registration_path }.to change(User, :count).by(-1)
    end
  end

  describe "GET /users/edit" do
    it "shows the demo account a notice instead of the form and Delete button" do
      sign_in demo

      get edit_user_registration_path

      expect(response.body).to include("public demo account")
      expect(response.body).not_to include("Delete my account")
    end

    it "shows a normal user the Delete button" do
      sign_in freelancer

      get edit_user_registration_path

      expect(response.body).to include("Delete my account")
    end
  end
end
