require "rails_helper"

RSpec.describe "The card on Settings", type: :system do
  let(:freelancer) do
    User.create!(email: "freelancer@example.com", password: "password123",
                 display_name: "Ana Cruz", reviewable: true)
  end

  before do
    freelancer.links.create!(label: "GitHub", url: "https://github.com/example")
    sign_in freelancer
    visit settings_path
    expect(page).to have_button("Add a link") # Hidden until the JavaScript starts
  end

  def card
    find(".profile-card")
  end

  it "changes as you type, and shows typed HTML as plain text" do
    fill_in "Your name", with: "Sam Lee"
    fill_in "Short bio", with: "<b>Rails</b> developer"

    expect(card).to have_text("Sam Lee")
    expect(card).to have_text("<b>Rails</b> developer")
  end

  it "uses the same initials rule as the saved profile" do
    [ "Juan Carlos de la Vega", "  cher ", "🎨 Ana Studio" ].each do |name|
      fill_in "Your name", with: name

      expect(card).to have_css(".profile-card-photo", exact_text: User.new(display_name: name).initials)
    end
  end

  it "adds links one at a time, up to 5" do
    expect(page).to have_css(".card-form-link", count: 1)

    click_on "Add a link"
    send_keys "Blog"
    expect(card).to have_text("Blog")

    3.times { click_on "Add a link" }
    expect(page).to have_css(".card-form-link", count: 5)
    expect(page).to have_no_button("Add a link")
  end

  it "takes a link off the card, and puts it back if you change your mind" do
    check "Remove GitHub", allow_label_click: true
    expect(card).to have_no_text("GitHub")

    uncheck "Remove GitHub", allow_label_click: true
    expect(card).to have_text("GitHub")
  end

  it "still shows a saved link's row when its boxes are empty and the save fails" do
    fill_in "Link 1 label", with: ""
    fill_in "Link 1 address", with: ""
    click_on "Save your card"

    expect(page).to have_css("[data-controller='focus']:focus", text: "Link label can't be blank")
    expect(page).to have_css(".card-form-link .error", text: "can't be blank")
  end

  it "matches the boxes after the Back button" do
    fill_in "Your name", with: "Sam Lee"
    click_on "Dashboard"
    expect(page).to have_current_path(dashboard_path)
    go_back

    expect(page).to have_field("Your name", with: "Sam Lee")
    expect(card).to have_text("Sam Lee")
  end
end
