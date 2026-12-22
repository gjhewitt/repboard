# == Schema Information
#
# Table name: users
#
#  id                     :bigint           not null, primary key
#  admin                  :boolean          default(FALSE), not null
#  avatar_url             :string
#  bio                    :text
#  display_name           :string
#  email                  :citext           default(""), not null
#  encrypted_password     :string           default(""), not null
#  links_count            :integer          default(0), not null
#  remember_created_at    :datetime
#  reset_password_sent_at :datetime
#  reset_password_token   :string
#  reviewable             :boolean          default(FALSE)
#  reviews_given_count    :integer          default(0), not null
#  reviews_received_count :integer          default(0), not null
#  slug                   :citext
#  created_at             :datetime         not null
#  updated_at             :datetime         not null
#
# Indexes
#
#  index_users_on_display_name          (display_name)
#  index_users_on_email                 (email) UNIQUE
#  index_users_on_reset_password_token  (reset_password_token) UNIQUE
#  index_users_on_slug                  (slug) UNIQUE
#
require "rails_helper"

RSpec.describe User, type: :model do
  describe "public rating stats" do
    let(:freelancer) do
      User.create!(email: "freelancer@example.com", password: "password123",
                   display_name: "Test Freelancer", reviewable: true)
    end

    def review_with(stars:, status:)
      client = User.create!(email: "#{status}@example.com", password: "password123",
                            display_name: "#{status.capitalize} Client", reviewable: false)
      Review.create!(reviewer: client, reviewee: freelancer, stars: stars,
                     body: "Solid work and good communication.", status: status,
                     flag_reason: ("spam" if status == "flagged"))
    end

    # Star values are picked so each wrong rule gives a different average:
    # published only = 5.0, all three = 2.7, published + flagged = 3.0
    before do
      review_with(stars: 5, status: "published")
      review_with(stars: 1, status: "flagged")
      review_with(stars: 2, status: "hidden")
    end

    it "counts published and flagged reviews, not hidden ones" do
      expect(freelancer.review_count).to eq(2)
    end

    it "averages published and flagged reviews, not hidden ones" do
      expect(freelancer.average_rating).to eq(3.0)
    end
  end

  describe "#demo_freelancer?" do
    def user_with(email, reviewable: true)
      User.new(email: email, reviewable: reviewable)
    end

    it "is true for the public demo account" do
      expect(user_with("demo@repboard.com")).to be_demo_freelancer
    end

    it "is true for a demo.freelancer.N account" do
      expect(user_with("demo.freelancer.3@repboard.com")).to be_demo_freelancer
    end

    it "is false when the number is not a digit" do
      expect(user_with("demo.freelancer.x@repboard.com")).not_to be_demo_freelancer
    end

    it "is false when something comes before demo" do
      expect(user_with("notdemo.freelancer.1@repboard.com")).not_to be_demo_freelancer
    end

    it "is false when something comes after the domain" do
      expect(user_with("demo.freelancer.1@repboard.com.evil.com")).not_to be_demo_freelancer
    end

    it "is false for a client with a demo email" do
      expect(user_with("demo.freelancer.2@repboard.com", reviewable: false)).not_to be_demo_freelancer
    end
  end

  describe "link limit" do
    let(:freelancer) do
      User.create!(email: "freelancer@example.com", password: "password123",
                   display_name: "Test Freelancer", reviewable: true)
    end
    let(:user) { User.find(freelancer.id) }

    before do
      5.times { |n| freelancer.links.create!(label: "Link #{n}", url: "https://example.com/#{n}") }
    end

    it "rejects a sixth link" do
      user.links.build(label: "Blog", url: "https://blog.example.com")

      expect(user).not_to be_valid
      expect(user.errors[:links]).to include("are limited to 5")
    end

    it "allows swapping one link for another at the limit" do
      user.links_attributes = [
        { id: freelancer.links.first.id, _destroy: "1" },
        { label: "Blog", url: "https://blog.example.com" }
      ]

      expect(user).to be_valid
    end
  end
end
