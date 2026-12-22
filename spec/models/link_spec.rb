# == Schema Information
#
# Table name: links
#
#  id         :bigint           not null, primary key
#  label      :string
#  url        :string
#  created_at :datetime         not null
#  updated_at :datetime         not null
#  user_id    :bigint           not null
#
# Indexes
#
#  index_links_on_user_id  (user_id)
#
# Foreign Keys
#
#  fk_rails_...  (user_id => users.id)
#
require "rails_helper"

RSpec.describe Link, type: :model do
  let(:user) do
    User.create!(email: "freelancer@example.com", password: "password123",
                 display_name: "Test Freelancer", reviewable: true)
  end

  describe "requiring a user" do
    it "is rejected by the database when validations are skipped" do
      link = Link.new(label: "GitHub", url: "https://github.com/example")

      expect { link.save(validate: false) }
        .to raise_error(ActiveRecord::NotNullViolation, /user_id/)
    end

    it "is invalid without a user" do
      link = Link.new(label: "GitHub", url: "https://github.com/example")

      expect(link).not_to be_valid
      expect(link.errors[:user]).to include("must exist")
    end

    it "saves with a user" do
      link = Link.new(user: user, label: "GitHub", url: "https://github.com/example")

      expect(link.save).to be(true)
    end
  end

  describe "cleaning up the url" do
    it "adds https:// when it's missing" do
      expect(Link.new(url: "google.com").url).to eq("https://google.com")
    end

    it "removes spaces around the url" do
      expect(Link.new(url: "  google.com  ").url).to eq("https://google.com")
    end

    it "keeps http:// as typed" do
      expect(Link.new(url: "http://example.com").url).to eq("http://example.com")
    end

    it "keeps https:// as typed" do
      expect(Link.new(url: "https://example.com").url).to eq("https://example.com")
    end

    it "leaves a blank url blank" do
      expect(Link.new(url: "").url).to eq("")
    end
  end

  describe "checking the url" do
    def link_with(url)
      Link.new(user: user, label: "My site", url: url)
    end

    it "accepts a site typed without https://" do
      expect(link_with("google.com")).to be_valid
    end

    it "accepts a page with an @ in its path" do
      expect(link_with("https://youtube.com/@example")).to be_valid
    end

    [
      "hello",                             # no dot, so it can't be a real site
      "me@example.com",                    # an email address
      "mailto:me@example.com",             # opens an email app
      "javascript:alert(document.cookie)", # runs code in the visitor's browser
      "ftp://example.com"                  # browsers don't open these
    ].each do |url|
      it "rejects #{url}" do
        link = link_with(url)

        expect(link).not_to be_valid
        expect(link.errors[:url]).to be_present
      end
    end
  end
end
