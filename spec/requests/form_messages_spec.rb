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
  end

  def box(name)
    response.parsed_body.at_css("[name='#{name}']")
  end

  # The hint and error a screen reader reads for this box, in order.
  def messages_for(box)
    box["aria-describedby"].to_s.split.map { |id| response.parsed_body.at_css("[id='#{id}']")&.text }
  end
end
