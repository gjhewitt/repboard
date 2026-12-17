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


  it "does not let the demo account change its settings" do
    demo = User.create!(email: "demo@repboard.com", password: "password123",
                        display_name: "Jordan Ellis", reviewable: true)
    sign_in demo

    patch settings_path, params: { user: { display_name: "Hacked", avatar_url: "https://evil.example/x.png" } }

    expect(response).to redirect_to(root_path)
    expect(flash[:alert]).to eq("You're not allowed to do that.")
    demo.reload
    expect(demo.display_name).to eq("Jordan Ellis")
    expect(demo.avatar_url).to be_nil
  end

  it "shows the demo account its settings without a Save button" do
    demo = User.create!(email: "demo@repboard.com", password: "password123",
                        display_name: "Jordan Ellis", reviewable: true)
    sign_in demo

    get settings_path

    expect(response.body).to include("read-only")
    expect(response.body).not_to include("Save Profile")
  end
end
