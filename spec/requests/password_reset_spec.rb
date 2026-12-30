require "rails_helper"

RSpec.describe "Password reset", type: :request do
  let(:sent_emails) { ActionMailer::Base.deliveries }
  let(:same_message) do
    "If that email has an account, a reset link is on its way. " \
      "Email is still being set up, so some addresses may not get one yet."
  end

  def create_user(email)
    User.create!(email: email, password: "password123", display_name: "Test User")
  end

  def ask_for_reset(email)
    post user_password_path, params: { user: { email: email } }
  end

  it "emails a reset link to a real account" do
    user = create_user("freelancer@example.com")

    expect { ask_for_reset(user.email) }.to change { sent_emails.count }.by(1)

    expect(sent_emails.last.to).to eq([ user.email ])
    expect(sent_emails.last[:from].to_s).to eq("RepBoard <onboarding@resend.dev>")
    expect(sent_emails.last.body.to_s).to include("reset_password_token=")
    expect(flash[:notice]).to eq(same_message)
  end

  it "says the email is in English" do
    user = create_user("freelancer@example.com")

    ask_for_reset(user.email)

    email = Nokogiri::HTML(sent_emails.last.body.to_s)
    expect(email.at_css("html")["lang"]).to eq("en")
  end

  it "shows the same message for an unknown email and sends nothing" do
    expect { ask_for_reset("nobody@example.com") }.not_to change { sent_emails.count }

    expect(flash[:notice]).to eq(same_message)
  end

  # A public login, and one of the other accounts demo_data creates.
  [ "demo@repboard.com", "demo.client.1@repboard.com" ].each do |email|
    it "shows the same message for #{email} and sends nothing" do
      create_user(email)

      expect { ask_for_reset(email) }.not_to change { sent_emails.count }

      expect(flash[:notice]).to eq(same_message)
    end
  end

  it "changes the password once, then the link stops working" do
    user = create_user("freelancer@example.com")
    ask_for_reset(user.email)
    token = sent_emails.last.body.to_s[/reset_password_token=([^"]+)/, 1]

    put user_password_path, params: { user: { reset_password_token: token, password: "first-change", password_confirmation: "first-change" } }
    expect(user.reload.valid_password?("first-change")).to be(true)

    # Devise signs you in after a reset. Sign out, or the second try never reaches the token check.
    sign_out user
    put user_password_path, params: { user: { reset_password_token: token, password: "second-change", password_confirmation: "second-change" } }

    expect(response).to have_http_status(422)
    expect(user.reload.valid_password?("first-change")).to be(true)
  end

  # Uses the real Resend gem with a fake key. WebMock answers instead of Resend.
  describe "when the email can't be sent" do
    let(:user) { create_user("freelancer@example.com") }
    let(:resend_request) { stub_request(:post, "https://api.resend.com/emails") }

    before do
      allow(Devise::Mailer).to receive(:delivery_method).and_return(:resend)
      allow(Resend).to receive(:api_key).and_return("fake-key")
      allow(Rollbar).to receive(:error)
    end

    it "shows the same message and reports it when Resend refuses" do
      refusal = { statusCode: 403, name: "validation_error", message: "You can only send testing emails to your own email address." }
      resend_request.to_return(status: 403, body: refusal.to_json, headers: { "Content-Type" => "application/json" })

      ask_for_reset(user.email)

      expect(flash[:notice]).to eq(same_message)
      expect(Rollbar).to have_received(:error).with(an_instance_of(Resend::Error), anything)
    end

    it "shows the same message and reports it when Resend can't be reached" do
      resend_request.to_timeout

      ask_for_reset(user.email)

      expect(flash[:notice]).to eq(same_message)
      expect(Rollbar).to have_received(:error).with(an_instance_of(Net::OpenTimeout), anything)
    end
  end
end
