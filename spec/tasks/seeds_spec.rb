require "rails_helper"
require "rake"

RSpec.describe "db/seeds.rb" do
  before(:all) do
    Rails.application.load_tasks unless Rake::Task.task_defined?("demo_data")
  end

  # Rake runs a task once per process. Without reenable, the second load
  # would do nothing and the "run twice" spec would prove nothing.
  def load_seeds
    Rake::Task["demo_data"].reenable
    expect { Rails.application.load_seed }.to output.to_stdout
  end

  it "creates the demo content" do
    load_seeds

    expect(User.find_by(email: "demo@repboard.com")).to be_present
    expect(User.count).to eq(15)
    expect(Review.count).to eq(20)
  end

  it "keeps the same rows when run twice" do
    load_seeds
    user_ids = User.ids
    review_ids = Review.ids

    load_seeds

    expect(User.ids).to match_array(user_ids)
    expect(Review.ids).to match_array(review_ids)
  end

  it "never deletes a real user or their review" do
    client = User.create!(email: "real.client@example.com", password: "password123",
                          display_name: "Real Client", reviewable: false)
    freelancer = User.create!(email: "real.freelancer@example.com", password: "password123",
                              display_name: "Real Freelancer", reviewable: true)
    review = Review.create!(reviewer: client, reviewee: freelancer, stars: 5,
                            body: "Real feedback from a real client.")

    load_seeds

    expect(User.where(id: [ client.id, freelancer.id ]).count).to eq(2)
    expect(Review.exists?(review.id)).to be(true)
  end

  it "is turned off for db:prepare on the test database" do
    expect(ActiveRecord::Base.connection_db_config.seeds?).to be(false)
  end
end
