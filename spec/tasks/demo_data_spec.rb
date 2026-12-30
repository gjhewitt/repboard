require "rails_helper"
require "rake"

RSpec.describe "demo_data rake task" do
  before(:all) do
    Rails.application.load_tasks unless Rake::Task.task_defined?("demo_data")
  end

  def run_task
    Rake::Task["demo_data"].reenable
    Rake::Task["demo_data"].invoke
  end

  it "leaves every count unchanged when run twice" do
    expect { run_task }.to output(/Demo data ready/).to_stdout

    users = User.count
    reviews = Review.count
    flagged = Review.flagged.count

    expect { run_task }.to output(/Demo data ready/).to_stdout

    expect(User.count).to eq(users)
    expect(Review.count).to eq(reviews)
    expect(Review.flagged.count).to eq(flagged)
  end

  it "creates the demo content on an empty database" do
    expect { run_task }.to output(/Demo data ready/).to_stdout

    expect(User.count).to eq(15)
    expect(Review.count).to eq(20)

    demo = User.find_by!(email: "demo@repboard.com")
    expect(demo.public_reviews.count).to eq(5)
    expect(demo.average_rating).to eq(4.0)
    expect(demo.slug).to eq(User::DEMO_PROFILE_SLUG)
  end

  it "never leaves a demo account as an admin" do
    User.create!(email: "demo@repboard.com", password: "password123",
                 display_name: "Demo Admin", reviewable: true, admin: true)

    expect { run_task }.to output(/Demo data ready/).to_stdout

    expect(User.where(admin: true)).to be_empty
  end

  it "brings a drifted demo account back in line, including its slug" do
    demo = User.create!(email: "demo@repboard.com", password: "password123",
                        display_name: "Demo Admin", bio: "Old bio", reviewable: false)
    demo.update!(display_name: "Demo Account")

    expect { run_task }.to output(/Demo data ready/).to_stdout

    demo.reload
    expect(demo.display_name).to eq("Jordan Ellis")
    expect(demo.reviewable).to be(true)
    expect(demo.slug).to eq(User::DEMO_PROFILE_SLUG)
    expect(demo.bio).to include("RepBoardDemo2026")
    expect(demo.valid_password?("RepBoardDemo2026")).to be(true)
  end

  it "flags exactly one review on the demo account, even after two runs" do
    2.times do
      expect { run_task }.to output(/Demo data ready/).to_stdout
    end

    demo = User.find_by!(email: "demo@repboard.com")
    flagged = demo.reviews_received.flagged
    expect(flagged.count).to eq(1)
    expect(flagged.first.flag_reason).to eq("not_a_client")
  end

    it "warns instead of failing when the flag was already used" do
    expect { run_task }.to output(/Demo data ready/).to_stdout

    demo = User.find_by!(email: "demo@repboard.com")
    demo.reviews_received.flagged.first.withdraw_flag

    expect { run_task }.to output(/can't be flagged again/).to_stdout
    expect(demo.reviews_received.flagged.count).to eq(0)
  end

  it "puts drifted demo review text back on a re-run without moving its date" do
    expect { run_task }.to output(/Demo data ready/).to_stdout

    review = Review.find_by!(
      reviewer: User.find_by!(email: "client@repboard.com"),
      reviewee: User.find_by!(email: "demo.freelancer.1@repboard.com")
    )
    original_body = review.body
    original_date = review.created_at
    review.update_columns(body: "Great packaging concepts from the old seed data.", stars: 1)

    expect { run_task }.to output(/Demo data ready/).to_stdout

    review.reload
    expect(review.body).to eq(original_body)
    expect(review.stars).to eq(4)
    expect(review.created_at).to eq(original_date)
  end

  it "makes demo freelancers join before their oldest reference, and never moves the date again" do
    expect { run_task }.to output(/Demo data ready/).to_stdout

    User.freelancers.each do |freelancer|
      expect(freelancer.created_at).to be < freelancer.reviews_received.minimum(:created_at)
    end
    join_dates = User.freelancers.pluck(:email, :created_at)

    expect { run_task }.to output(/Demo data ready/).to_stdout

    expect(User.freelancers.pluck(:email, :created_at)).to match_array(join_dates)
  end
end
