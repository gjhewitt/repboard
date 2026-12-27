require "rails_helper"

# Crashes the app on purpose, then reads what Rollbar would have been sent.
RSpec.describe "Error reporting", type: :request do
  let(:freelancer) do
    User.create!(email: "freelancer@example.com", password: "password123",
                 display_name: "Test Freelancer", reviewable: true)
  end
  let(:client) do
    User.create!(email: "client@example.com", password: "password123",
                 display_name: "Test Client", reviewable: false)
  end
  let(:reports) { [] }
  let(:report) { JSON.parse(reports.first)["data"] }

  # Rollbar is off in tests. Turn it on with a fake token and catch what it sends.
  before do
    stub_request(:post, "https://api.rollbar.com/api/1/item/").to_return do |request|
      reports << request.body
      { status: 200 }
    end

    Rollbar.configure do |config|
      config.enabled = true
      config.access_token = "fake-token"
    end
  end

  after do
    Rollbar.configure do |config|
      config.enabled = false
      config.access_token = nil
    end
  end

  def crash_while_leaving_a_review
    allow(CreateReview).to receive(:new).and_raise("Something broke")
    sign_in client

    expect {
      post reviews_path, params: { review: { reviewee_id: freelancer.id, stars: 5, body: "Great work, delivered on time." } }
    }.to raise_error("Something broke")
  end

  it "says what broke, where, and the id of the user who hit it" do
    crash_while_leaving_a_review

    expect(report["body"]["trace"]["exception"]["message"]).to eq("Something broke")
    expect(report["context"]).to eq("reviews#create")
    expect(report["person"]["id"]).to eq(client.id)
  end

  it "leaves out the review text, cookies, headers and IP address" do
    crash_while_leaving_a_review

    expect(report["request"].keys).to contain_exactly("method", "params", "request_id")
    expect(reports.first).not_to include("Great work")
  end

  it "leaves out reset tokens and passwords" do
    allow(User).to receive(:reset_password_by_token).and_raise("Something broke")
    reset_form = { reset_password_token: "secret-token", password: "new-password", password_confirmation: "new-password" }

    # The browser also sends the page it came from, and that URL has the token in it.
    expect {
      put user_password_path, params: { user: reset_form },
                              headers: { "Referer" => edit_user_password_url(reset_password_token: "secret-token") }
    }.to raise_error("Something broke")

    expect(reports.first).not_to include("secret-token")
    expect(reports.first).not_to include("new-password")
  end

  it "leaves out emails and the reset token when a reset email can't be sent" do
    refusal = { statusCode: 403, message: "You can only send testing emails to your own email address (owner@example.com)." }
    stub_request(:post, "https://api.resend.com/emails")
      .to_return(status: 403, body: refusal.to_json, headers: { "Content-Type" => "application/json" })
    allow(Devise::Mailer).to receive(:delivery_method).and_return(:resend)
    allow(Resend).to receive(:api_key).and_return("fake-key")
    allow(Devise.token_generator).to receive(:generate).and_return([ "secret-token", "hashed-token" ])

    post user_password_path, params: { user: { email: freelancer.email } }

    expect(reports.size).to eq(1)

    expect(report["body"]["trace"]["exception"]["class"]).to eq("Resend::Error")
    expect(reports.first).not_to include("secret-token")
    expect(reports.first).not_to include("owner@example.com")
    expect(reports.first).not_to include(freelancer.email)
  end

  it "leaves out emails, even when a database error repeats one" do
    allow_any_instance_of(User).to receive(:save).and_raise(
      ActiveRecord::RecordNotUnique, "duplicate key value\nDETAIL:  Key (email)=(new@example.com) already exists."
    )

    expect {
      post user_registration_path, params: { user: { email: "new@example.com", password: "password123", display_name: "New Client" } }
    }.to raise_error(ActiveRecord::RecordNotUnique)

    expect(reports.first).to include("duplicate key value")
    expect(reports.first).not_to include("new@example.com")
  end

  it "ignores a review that doesn't exist" do
    sign_in client

    delete review_path(0)

    expect(response).to have_http_status(:not_found)
    expect(reports).to be_empty
  end

  it "reports a failed background job without its arguments" do
    failing_job = Class.new(ApplicationJob) { def perform(_email) = raise("Something broke") }
    stub_const("FailingJob", failing_job)

    expect { FailingJob.perform_now("new@example.com") }.to raise_error("Something broke")

    expect(report["body"]["trace"]["extra"]["job"]).to eq("FailingJob")
    expect(reports.first).not_to include("new@example.com")
  end
end
