require "rails_helper"

RSpec.describe "Home", type: :request do
  let(:freelancer) do
    User.create!(email: "freelancer@example.com", password: "password123",
                 display_name: "Test Freelancer", reviewable: true)
  end
  let(:client) do
    User.create!(email: "client@example.com", password: "password123",
                 display_name: "Test Client", reviewable: false)
  end

  # Looks in one part of the page, because the footer has a demo link on every page.
  def demo_links_in(area)
    response.parsed_body.css("#{area} a[href='/profile/demo']").map(&:text)
  end

  describe "GET /" do
    it "shows a signed-out visitor the home page and the demo button" do
      get root_path

      expect(response).to have_http_status(:ok)
      expect(demo_links_in("main")).to eq([ "See a demo profile" ])
    end

    it "sends a signed-in freelancer to their dashboard" do
      sign_in freelancer

      get root_path

      expect(response).to redirect_to("/dashboard")
    end

    it "sends a signed-in client to their own dashboard" do
      sign_in client

      get root_path

      expect(response).to redirect_to("/client-dashboard")
    end
  end

  it "still shows the welcome message after a real sign-in" do
    post user_session_path, params: { user: { email: freelancer.email, password: "password123" } }
    follow_redirect! # to "/"
    follow_redirect! # to the dashboard

    expect(request.path).to eq("/dashboard")
    expect(response.body).to include("Signed in successfully.")
  end

  it "sends a client who opens the freelancer dashboard to their own, and says why" do
    sign_in client

    get dashboard_path
    follow_redirect! # to "/"
    follow_redirect! # to the client dashboard

    expect(request.path).to eq("/client-dashboard")
    expect(response.parsed_body.at_css("main").text).to include("You're not allowed to do that.")
  end

  describe "the demo profile link" do
    it "is in the footer for a signed-in freelancer" do
      sign_in freelancer

      get dashboard_path

      expect(demo_links_in("footer")).to eq([ "See a demo profile" ])
    end

    it "is what a client with no reviews gets, instead of a link back to the same page" do
      sign_in client

      get client_dashboard_path

      expect(demo_links_in("main")).to eq([ "See a demo profile" ])
      expect(response.parsed_body.css("main a[href='/']")).to be_empty
    end
  end
end
