require "rails_helper"

RSpec.describe "Settings", type: :request do
  let(:freelancer) do
    User.create!(email: "freelancer@example.com", password: "password123",
                 display_name: "Test Freelancer", reviewable: true)
  end

  it "lets a signed-in user update their profile" do
    sign_in freelancer

    patch settings_path, params: { user: { display_name: "New Name" } }

    expect(response).to redirect_to("/settings")
    expect(freelancer.reload.display_name).to eq("New Name")
  end
end
