require "rails_helper"

RSpec.describe "Failed saves", type: :request do
  it "says so in the title and lists the problems on Settings" do
    sign_in User.create!(email: "freelancer@example.com", password: "password123",
                         display_name: "Test Freelancer", reviewable: true)

    patch settings_path, params: { user: { display_name: "" } }

    expect(response.parsed_body.title).to eq("Error: Settings | RepBoard")
    expect(error_list&.text).to include("Your name can't be blank")
  end

  it "says so in the title and lists the problems on sign up" do
    post user_registration_path, params: {
      user: { display_name: "", email: "new@example.com", reviewable: "1",
              password: "password123", password_confirmation: "password123" }
    }

    expect(response.parsed_body.title).to eq("Error: Create Your Account | RepBoard")
    expect(error_list&.text).to include("Your name can't be blank")
  end

  # The alert, but only inside a box that focus can move to.
  def error_list
    response.parsed_body.at_css("main [data-controller='focus'][tabindex='-1'] [role='alert']")
  end
end
