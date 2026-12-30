require "rails_helper"

RSpec.describe "Dashboards", type: :request do
  let(:freelancer) do
    User.create!(email: "freelancer@example.com", password: "password123",
                 display_name: "Test Freelancer", reviewable: true)
  end
  let(:client) do
    User.create!(email: "client@example.com", password: "password123",
                 display_name: "Test Client", reviewable: false)
  end

  describe "GET /dashboard" do
    it "shows a freelancer their dashboard" do
      sign_in freelancer

      get dashboard_path

      expect(response).to have_http_status(:ok)
    end

    it "redirects a client with an alert" do
      sign_in client

      get dashboard_path

      expect(response).to redirect_to(root_path)
      expect(flash[:alert]).to eq("You're not allowed to do that.")
    end

    it "shows a freelancer the flag controls" do
      Review.create!(reviewer: client, reviewee: freelancer, stars: 5, body: "Great work, delivered on time.")
      sign_in freelancer

      get dashboard_path

      expect(response.body).to include("Flag as disputed")
      expect(response.body).not_to include("public demo account")
    end

    it "shows the public demo account a note instead of the flag controls" do
      jordan = User.create!(email: "demo@repboard.com", password: "password123",
                            display_name: "Jordan Ellis", reviewable: true)
      other_client = User.create!(email: "other@example.com", password: "password123",
                                  display_name: "Other Client", reviewable: false)
      Review.create!(reviewer: client, reviewee: jordan, stars: 5, body: "Great work, delivered on time.")
      flagged = Review.create!(reviewer: other_client, reviewee: jordan, stars: 2, body: "Slow to reply to our request.")
      flagged.flag("not_a_client")
      sign_in jordan

      get dashboard_path

      expect(response.body).to include("public demo account")
      expect(response.body).not_to include("Flag as disputed")
      expect(response.body).not_to include("Withdraw flag")
    end

    it "links a freelancer to their own profile" do
      sign_in freelancer

      get dashboard_path

      link = response.parsed_body.at_css("a[href='#{profile_path(freelancer.slug)}']")
      expect(link&.text).to eq("View Profile")
    end

    it "gives the copy button the full profile link" do
      sign_in freelancer

      get dashboard_path

      source = response.parsed_body.at_css("[data-controller='clipboard'] input[data-clipboard-target='source']")
      expect(source["value"]).to eq(profile_url(freelancer.slug))
    end

    it "leaves out the rating chart when there are no reviews" do
      sign_in freelancer

      get dashboard_path

      expect(response.body).not_to include("Rating Over Time")
      expect(response.body).to include("No reviews yet")
    end

    it "leaves out the rating chart when an admin hid the only review" do
      review = Review.create!(reviewer: client, reviewee: freelancer, stars: 1, body: "Never worked with this person.")
      review.flag("not_a_client")
      review.hide
      sign_in freelancer

      get dashboard_path

      expect(response.body).not_to include("Rating Over Time")
      expect(response.body).to include("Hidden by admin")
    end

    it "shows the rating chart when there is a published review" do
      Review.create!(reviewer: client, reviewee: freelancer, stars: 5, body: "Great work, delivered on time.")
      sign_in freelancer

      get dashboard_path

      expect(response.body).to include("Rating Over Time")
    end

    it "gives the star filter a label" do
      sign_in freelancer

      get dashboard_path

      filter = response.parsed_body.at_css("select[name='stars']")
      label = response.parsed_body.at_css("label[for='#{filter["id"]}']")
      expect(label&.text).to eq("Filter by stars")
    end

    it "says no reviews match when a star filter finds nothing" do
      Review.create!(reviewer: client, reviewee: freelancer, stars: 5, body: "Great work, delivered on time.")
      sign_in freelancer

      get dashboard_path(stars: 1)

      expect(response.body).to include("No reviews with that rating")
      expect(response.body).not_to include("No reviews yet")
      links_to_dashboard = response.parsed_body.css("a[href='#{dashboard_path}']").map(&:text)
      expect(links_to_dashboard).to include("Show all reviews")
    end
  end

  describe "GET /client-dashboard" do
    it "shows a client their reviews" do
      sign_in client

      get client_dashboard_path

      expect(response).to have_http_status(:ok)
    end

    it "redirects a freelancer with an alert" do
      sign_in freelancer

      get client_dashboard_path

      expect(response).to redirect_to(root_path)
      expect(flash[:alert]).to eq("You're not allowed to do that.")
    end

    it "lets a client delete their own review" do
      Review.create!(reviewer: client, reviewee: freelancer, stars: 5, body: "Great work, delivered on time.")
      sign_in client

      get client_dashboard_path

      expect(response.body).to include("Delete")
    end

    it "hides Delete from the public demo client" do
      demo_client = User.create!(email: "client@repboard.com", password: "password123",
                                 display_name: "Casey Morgan", reviewable: false)
      Review.create!(reviewer: demo_client, reviewee: freelancer, stars: 5, body: "Great work, delivered on time.")
      sign_in demo_client

      get client_dashboard_path

      expect(response.body).to include("Great work, delivered on time.")
      expect(response.body).not_to include("Delete")
    end

    it "gives each Share button its own freelancer's full profile link" do
      other_freelancer = User.create!(email: "other@example.com", password: "password123",
                                      display_name: "Other Freelancer", reviewable: true)
      Review.create!(reviewer: client, reviewee: freelancer, stars: 5, body: "Great work, delivered on time.")
      Review.create!(reviewer: client, reviewee: other_freelancer, stars: 4, body: "Good work, a little late.")
      sign_in client

      get client_dashboard_path

      share_buttons = response.parsed_body.css("[data-controller='clipboard']")
      links = share_buttons.map { |share| share.at_css("input[data-clipboard-target='source']")["value"] }
      expect(links).to contain_exactly(profile_url(freelancer.slug), profile_url(other_freelancer.slug))
    end

    it "has no inline JavaScript" do
      Review.create!(reviewer: client, reviewee: freelancer, stars: 5, body: "Great work, delivered on time.")
      sign_in client

      get client_dashboard_path

      expect(response.parsed_body.css("[onclick], [onmouseover], [onmouseout]")).to be_empty
    end
  end
end
