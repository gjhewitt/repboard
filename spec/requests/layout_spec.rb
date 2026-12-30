require "rails_helper"

RSpec.describe "Layout", type: :request do
  let(:freelancer) do
    User.create!(email: "freelancer@example.com", password: "password123",
                 display_name: "Pat O'Brien", reviewable: true)
  end
  let(:client) do
    User.create!(email: "client@example.com", password: "password123",
                 display_name: "Test Client", reviewable: false)
  end
  let(:admin) do
    User.create!(email: "admin@example.com", password: "password123",
                 display_name: "Site Admin", reviewable: false, admin: true)
  end

  def title_of(path)
    get path
    response.parsed_body.title
  end

  it "says the page is in English" do
    get root_path

    expect(response.parsed_body.at_css("html")["lang"]).to eq("en")
  end

  it "starts with a skip link that points to an id on the page" do
    get root_path

    link = response.parsed_body.at_css("body a")
    expect(link.text).to eq("Skip to main content")
    expect(response.parsed_body.at_css(link["href"])).not_to be_nil
  end

  it "gives each signed-out page its own title" do
    expect(title_of(root_path)).to eq("Client references for freelancers | RepBoard")
    expect(title_of(new_user_session_path)).to eq("Sign In | RepBoard")
    expect(title_of(new_user_registration_path)).to eq("Create Your Account | RepBoard")
    expect(title_of(new_user_password_path)).to eq("Forgot your password? | RepBoard")
  end

  it "gives each signed-in page its own title" do
    sign_in freelancer
    expect(title_of(dashboard_path)).to eq("Dashboard | RepBoard")
    expect(title_of(settings_path)).to eq("Settings | RepBoard")
    expect(title_of(edit_user_registration_path)).to eq("Your account | RepBoard")

    sign_in client
    expect(title_of(client_dashboard_path)).to eq("My Reviews | RepBoard")

    sign_in admin
    expect(title_of(admin_reviews_path)).to eq("Moderation queue | RepBoard")
  end

  it "shows an apostrophe in a freelancer's name correctly in the title" do
    expect(title_of(profile_path(freelancer.slug))).to eq("Pat O'Brien | RepBoard")
  end

  it "says Sign In, not Log in, on the sign-in and forgot password pages" do
    get new_user_session_path
    expect(response.parsed_body.at_css("main input[type='submit']")["value"]).to eq("Sign In")

    get new_user_password_path
    expect(response.parsed_body.css("main a").map(&:text)).to eq([ "Sign In", "Sign up" ])
  end
end
