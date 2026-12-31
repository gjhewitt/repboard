require "rails_helper"

RSpec.describe "Form messages", type: :request do
  describe "sign up" do
    it "ties the password hint to its box" do
      get new_user_registration_path

      expect(messages_for(box("user[password]"))).to eq([ "6 characters minimum" ])
    end

    it "marks a blank name as invalid and ties the error to its box" do
      post user_registration_path, params: {
        user: { display_name: "", email: "new@example.com", reviewable: "1",
                password: "password123", password_confirmation: "password123" }
      }

      name_box = box("user[display_name]")
      expect(name_box["aria-invalid"]).to eq("true")
      expect(messages_for(name_box)).to eq([ "can't be blank" ])
    end

    it "gives the browser the model's length limits" do
      get new_user_registration_path

      expect(box("user[display_name]")["maxlength"]).to eq("60")
      expect(box("user[bio]")["maxlength"]).to eq("500")
      expect(box("user[password]")["minlength"]).to eq("6")
    end
  end

  describe "Settings" do
    before do
      sign_in User.create!(email: "freelancer@example.com", password: "password123",
                           display_name: "Test Freelancer", reviewable: true)
    end

    it "ties the photo's hint and error to its box, in that order" do
      patch settings_path, params: { user: { avatar_url: "me.jpg" } }

      photo_box = box("user[avatar_url]")
      expect(photo_box["aria-invalid"]).to eq("true")
      expect(messages_for(photo_box)).to match([ /\AOptional\. Link to the photo itself/, /\Amust be a link to a photo/ ])
    end

    it "marks only the box with the bad link address" do
      patch settings_path, params: { user: { links_attributes: { "0" => { label: "Blog", url: "not-a-url" } } } }

      invalid_boxes = response.parsed_body.css("[aria-invalid='true']").map { |box| box["name"] }
      expect(invalid_boxes).to eq([ "user[links_attributes][0][url]" ])
      expect(response.parsed_body.at_css("main [role='alert']").text).to include("Link address must be a web address")
    end

    it "requires only Your Name" do
      get settings_path

      expect(response.parsed_body.css("[required]").map { |box| box["name"] }).to eq([ "user[display_name]" ])
    end
  end

  def box(name)
    response.parsed_body.at_css("[name='#{name}']")
  end

  # The hint and error a screen reader reads for this box, in order.
  def messages_for(box)
    box["aria-describedby"].to_s.split.map { |id| response.parsed_body.at_css("[id='#{id}']")&.text }
  end
end
