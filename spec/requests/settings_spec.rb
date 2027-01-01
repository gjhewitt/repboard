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

  it "puts the success message inside main, without aria-live" do
    sign_in freelancer

    patch settings_path, params: { user: { display_name: "New Name" } }
    follow_redirect!

    message = response.parsed_body.at_css("main [role='alert']")
    expect(message&.text).to include("Profile updated!")
    expect(message["aria-live"]).to be_nil
  end

  it "shows the success message once after saving" do
    sign_in freelancer

    patch settings_path, params: { user: { display_name: "New Name" } }
    follow_redirect!

    expect(response.body.scan("Profile updated!").size).to eq(1)
  end

  it "uses the box's label in the error when the name is blank" do
    sign_in freelancer

    patch settings_path, params: { user: { display_name: "" } }

    expect(response).to have_http_status(422)
    expect(response.parsed_body.at_css("main [role='alert']").text).to include("Your name can't be blank")
  end

  it "lets the browser fill in the name on sign up and Settings" do
    get new_user_registration_path
    expect(name_box["autocomplete"]).to eq("name")

    sign_in freelancer
    get settings_path
    expect(name_box["autocomplete"]).to eq("name")
  end

  def name_box
    response.parsed_body.at_css("input[name='user[display_name]']")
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
    expect(response.parsed_body.at_css("main form [type='submit']")).to be_nil
  end

  it "does not let the demo account change its links" do
    demo = User.create!(email: "demo@repboard.com", password: "password123",
                        display_name: "Jordan Ellis", reviewable: true)
    link = demo.links.create!(label: "GitHub", url: "https://github.com/example")
    sign_in demo

    patch settings_path, params: { user: { links_attributes: { "0" => { id: link.id, _destroy: "1" } } } }

    expect(response).to redirect_to(root_path)
    expect(Link.exists?(link.id)).to be(true)
  end

  it "has one h1, then one h2 for the links" do
    sign_in freelancer

    get settings_path

    headings = response.parsed_body.css("h1, h2, h3, h4, h5, h6").map(&:name)
    expect(headings).to eq([ "h1", "h2" ])
  end

  describe "the card" do
    before { sign_in freelancer }

    def card
      response.parsed_body.at_css("main .profile-card")
    end

    it "shows what clients see" do
      freelancer.update!(bio: "Rails developer in Chicago")
      freelancer.links.create!(label: "GitHub", url: "https://github.com/example")

      get settings_path

      expect(card&.text).to include(freelancer.display_name, "Rails developer in Chicago", "GitHub", "0 references")
    end

    it "has every hook the live card needs" do
      get settings_path

      hooks = response.parsed_body.css("[data-card-preview-target]").map { |element| element["data-card-preview-target"] }
      expect(hooks.tally).to eq("nameBox" => 1, "bioBox" => 1, "photoBox" => 1, "row" => 5,
                                "name" => 1, "initials" => 1, "bio" => 1, "photo" => 1, "links" => 1)
    end

    it "leaves no empty space on the card when there are no links" do
      get settings_path

      expect(card.at_css(".profile-card-links")&.inner_html).to eq("")
    end

    it "leaves out a link marked for removal after a failed save" do
      github = freelancer.links.create!(label: "GitHub", url: "https://github.com/example")
      freelancer.links.create!(label: "Portfolio", url: "https://example.com")

      patch settings_path, params: { user: { avatar_url: "me.jpg", links_attributes: { "0" => { id: github.id, _destroy: "1" } } } }

      expect(response).to have_http_status(422)
      expect(card.css(".profile-card-link").map(&:text)).to eq([ "Portfolio" ])
    end

    it "never links to an address that was refused" do
      patch settings_path, params: { user: { links_attributes: { "0" => { label: "Bad", url: "javascript:alert(1)" } } } }

      expect(card&.text).to include("Bad")
      expect(card.css("a")).to be_empty
    end
  end

  describe "profile photo" do
    before { sign_in freelancer }

    it "saves a photo typed without https://" do
      patch settings_path, params: { user: { avatar_url: "example.com/me.jpg" } }

      expect(response).to redirect_to("/settings")
      expect(freelancer.reload.avatar_url).to eq("https://example.com/me.jpg")
    end

    it "uses a plain text field with a url keyboard on phones" do
      get settings_path

      field = response.parsed_body.at_css("input[name='user[avatar_url]']")
      expect(field["type"]).to eq("text")
      expect(field["inputmode"]).to eq("url")
    end

    it "shows an error that matches the field's label" do
      patch settings_path, params: { user: { avatar_url: "me.jpg" } }

      expect(response).to have_http_status(422)
      expect(response.body).to include("Photo URL must be a link to a photo")
    end
  end

  describe "profile links" do
    let!(:github) { freelancer.links.create!(label: "GitHub", url: "https://github.com/example") }

    before { sign_in freelancer }

    def url_fields
      response.parsed_body.css("input[name$='[url]']")
    end

    it "fills the form up to 5 rows when a link is already saved" do
      get settings_path

      expect(url_fields.map { |field| field["value"] })
        .to eq([ "https://github.com/example", nil, nil, nil, nil ])
    end

    it "gives every link box its own label" do
      get settings_path

      boxes = response.parsed_body.css("input[type='text'][name*='links_attributes']")
      labels = boxes.map { |box| response.parsed_body.at_css("label[for='#{box["id"]}']")&.text }
      expect(labels).to eq((1..5).flat_map { |number| [ "Link #{number} label", "Link #{number} address" ] })
    end

    it "shows a Remove checkbox on the saved link only" do
      get settings_path

      checkboxes = response.parsed_body.css("input[type='checkbox'][name$='[_destroy]']")
      expect(checkboxes.size).to eq(1)
      expect(response.parsed_body.at_css("label[for='#{checkboxes.first["id"]}']").text.squish).to eq("Remove GitHub")
    end

    it "has an Add a link button that can't submit the form and stays hidden without JavaScript" do
      get settings_path

      button = response.parsed_body.at_css("[data-link-rows-target='button']")
      expect(button&.text).to eq("Add a link")
      expect(button["type"]).to eq("button")
      expect(button["hidden"]).not_to be_nil
      expect(button["data-action"]).to eq("link-rows#add")
    end

    it "gives the Add a link button all 5 rows to work with" do
      get settings_path

      expect(response.parsed_body.css("[data-controller='link-rows'] [data-link-rows-target='row']").size).to eq(5)
    end

    it "removes a link and lowers links_count" do
      expect {
        patch settings_path, params: { user: { links_attributes: { "0" => { id: github.id, _destroy: "1" } } } }
      }.to change { freelancer.reload.links_count }.from(1).to(0)

      expect(Link.exists?(github.id)).to be(false)
    end

    it "adds a second link" do
      expect {
        patch settings_path, params: { user: { links_attributes: { "0" => { label: "Blog", url: "https://blog.example.com" } } } }
      }.to change { freelancer.reload.links_count }.from(1).to(2)
    end

    it "saves a link typed without https://" do
      patch settings_path, params: { user: { links_attributes: { "0" => { label: "Google", url: "google.com" } } } }

      expect(response).to redirect_to("/settings")
      expect(Link.last.url).to eq("https://google.com")
    end

    it "uses plain text url fields with a url keyboard on phones" do
      get settings_path

      expect(url_fields.map { |field| field["type"] }.uniq).to eq([ "text" ])
      expect(url_fields.map { |field| field["inputmode"] }.uniq).to eq([ "url" ])
    end

    it "ignores blank new rows" do
      expect {
        patch settings_path, params: { user: { links_attributes: { "0" => { label: "", url: "" } } } }
      }.not_to change(Link, :count)

      expect(response).to redirect_to("/settings")
    end

    it "shows the error and still fills the form to 5 rows when a link is invalid" do
      patch settings_path, params: { user: { links_attributes: { "0" => { label: "Blog", url: "not-a-url" } } } }

      expect(response).to have_http_status(422)
      expect(response.body).to include("must be a web address, like https://example.com")
      expect(url_fields.size).to eq(5)
    end
  end
end
