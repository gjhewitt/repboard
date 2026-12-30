require "rails_helper"

RSpec.describe "Profiles", type: :request do
  describe "GET /profile/:slug" do
    let(:freelancer) do
      User.create!(email: "freelancer@example.com", password: "password123",
                   display_name: "Test Freelancer", reviewable: true)
    end

    def review_with(status:, body:, created_at: Time.current)
      client = User.create!(email: "#{status}@example.com", password: "password123",
                            display_name: "#{status.capitalize} Client", reviewable: false)
      Review.create!(reviewer: client, reviewee: freelancer, stars: 3, body: body, status: status,
                     flag_reason: ("spam" if status == "flagged"), created_at: created_at)
    end

    it "shows a flagged review with the disputed label" do
      review_with(status: "flagged", body: "Flagged review that should still show.")

      get profile_path(freelancer.slug)

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Flagged review that should still show.")
      expect(response.body).to include("Disputed by freelancer")
    end

    it "does not label a published review as disputed" do
      review_with(status: "published", body: "Published review with no dispute.")

      get profile_path(freelancer.slug)

      expect(response.body).to include("Published review with no dispute.")
      expect(response.body).not_to include("Disputed by freelancer")
    end

    it "does not show a hidden review" do
      review_with(status: "hidden", body: "Hidden review that should not show.")

      get profile_path(freelancer.slug)

      expect(response).to have_http_status(:ok)
      expect(response.body).not_to include("Hidden review that should not show.")
    end

    it "counts the references visitors can see and shows no average", :aggregate_failures do
      review_with(status: "published", body: "Published review that counts.")
      review_with(status: "flagged", body: "Flagged review that still counts.")
      review_with(status: "hidden", body: "Hidden review that doesn't count.")

      get profile_path(freelancer.slug)

      page = response.parsed_body.at_css("main").text
      expect(page).to include("See all 2 references")
      expect(page).not_to include("3.0")
    end

    it "shows an older review's disputed label only in the full list", :aggregate_failures do
      review_with(status: "flagged", body: "Older review from a client.", created_at: 2.days.ago)
      review_with(status: "published", body: "Newest review from a client.", created_at: 1.day.ago)

      get profile_path(freelancer.slug)

      page = response.parsed_body
      full_list = page.css("details")
      expect(full_list.text).to include("Disputed")

      full_list.remove
      expect(page.text).not_to include("Disputed")
    end

    it "shows each reference only once", :aggregate_failures do
      review_with(status: "flagged", body: "Older review from a client.", created_at: 2.days.ago)
      review_with(status: "published", body: "Newest review from a client.", created_at: 1.day.ago)

      get profile_path(freelancer.slug)

      page = response.parsed_body.at_css("main").text
      expect(page).to include("Older review from a client.").once
      expect(page).to include("Newest review from a client.").once
    end

    it "has a button label for opening the list and one for closing it", :aggregate_failures do
      review_with(status: "flagged", body: "Older review from a client.", created_at: 2.days.ago)
      review_with(status: "published", body: "Newest review from a client.", created_at: 1.day.ago)

      get profile_path(freelancer.slug)

      button = response.parsed_body.at_css("summary").text
      expect(button).to include("See all 2 references")
      expect(button).to include("Hide references")
    end

    it "says so when there are no references yet", :aggregate_failures do
      get profile_path(freelancer.slug)

      page = response.parsed_body.at_css("main")
      expect(page.text).to include("No references yet")
      expect(page.at_css("details")).to be_nil
    end

    it "gives the copy button the full profile link, even with no references" do
      get profile_path(freelancer.slug)

      sources = response.parsed_body.css("[data-controller='clipboard'] input[data-clipboard-target='source']")
      expect(sources.map { |source| source["value"] }).to eq([ profile_url(freelancer.slug) ])
    end

    it "shows the demo client a notice instead of the review form on a real profile" do
      demo_client = User.create!(email: "client@repboard.com", password: "password123",
                                 display_name: "Casey Morgan", reviewable: false)
      sign_in demo_client

      get profile_path(freelancer.slug)

      expect(response.body).to include("This is a read-only demo account")
      expect(response.body).not_to include("Leave a Review")
    end

    it "labels a demo freelancer's profile as a demo" do
      demo_freelancer = User.create!(email: "demo.freelancer.1@repboard.com", password: "password123",
                                     display_name: "Maya Okonkwo", reviewable: true)

      get profile_path(demo_freelancer.slug)

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("not real client feedback")
    end

    it "labels the public demo account's profile as a demo" do
      demo_account = User.create!(email: "demo@repboard.com", password: "password123",
                                  display_name: "Jordan Ellis", reviewable: true)

      get profile_path(demo_account.slug)

      expect(response.body).to include("not real client feedback")
    end

    it "does not ask visitors to sign in and review a demo profile" do
      demo_freelancer = User.create!(email: "demo.freelancer.1@repboard.com", password: "password123",
                                     display_name: "Maya Okonkwo", reviewable: true)

      get profile_path(demo_freelancer.slug)

      expect(response.body).to include("This is a demo profile")
      expect(response.body).not_to include("Sign in to leave a review")
    end

    it "shows a client the review form on a real profile but not on a demo one" do
      demo_freelancer = User.create!(email: "demo.freelancer.1@repboard.com", password: "password123",
                                     display_name: "Maya Okonkwo", reviewable: true)
      client = User.create!(email: "client@example.com", password: "password123",
                            display_name: "Test Client", reviewable: false)
      sign_in client

      get profile_path(freelancer.slug)
      expect(response.body).to include("Leave a Review")

      get profile_path(demo_freelancer.slug)
      expect(response.body).to include("This is a demo profile")
      expect(response.body).not_to include("Leave a Review")
    end

    it "does not label a real freelancer's profile as a demo" do
      get profile_path(freelancer.slug)

      expect(response).to have_http_status(:ok)
      expect(response.body).not_to include("not real client feedback")
    end

    it "loads the profile of a freelancer whose name has no English letters" do
      li_ming = User.create!(email: "liming@example.com", password: "password123",
                             display_name: "李明", reviewable: true)

      get profile_path(li_ming.slug)

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("李明")
    end

    it "shows links oldest first" do
      freelancer.links.create!(label: "Newer link", url: "https://new.example.com", created_at: 1.day.ago)
      freelancer.links.create!(label: "Older link", url: "https://old.example.com", created_at: 2.days.ago)

      get profile_path(freelancer.slug)

      expect(response.body.index("Older link")).to be < response.body.index("Newer link")
    end

    it "marks profile links as user-generated" do
      freelancer.links.create!(label: "GitHub", url: "https://github.com/example")

      get profile_path(freelancer.slug)

      link = response.parsed_body.at_css("a[href='https://github.com/example']")
      expect(link["rel"]).to eq("nofollow ugc noopener")
    end

    it "describes the profile photo for screen readers" do
      freelancer.update!(avatar_url: "https://example.com/me.jpg")

      get profile_path(freelancer.slug)

      photo = response.parsed_body.at_css("img[src='https://example.com/me.jpg']")
      expect(photo["alt"]).to eq("Photo of Test Freelancer")
    end

    it "keeps the initials behind the photo, in case it doesn't load" do
      freelancer.update!(avatar_url: "https://example.com/me.jpg")

      get profile_path(freelancer.slug)

      tile = response.parsed_body.at_css(".profile-card-photo")
      expect(tile.text).to include("TF")
    end

    it "shows the month the freelancer joined" do
      freelancer.update!(created_at: Time.utc(2026, 6, 15))

      get profile_path(freelancer.slug)

      expect(response.parsed_body.at_css("main").text).to include("On RepBoard since Jun 2026")
    end

    it "does not let Rails turn off the Submit Review button" do
      client = User.create!(email: "client@example.com", password: "password123",
                            display_name: "Test Client", reviewable: false)
      sign_in client

      get profile_path(freelancer.slug)

      button = response.parsed_body.at_css("input[type='submit'][value='Submit Review']")
      expect(button.key?("data-disable-with")).to be(false)
    end
  end
end
