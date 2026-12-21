require "rails_helper"

RSpec.describe Sluggable, type: :model do
  def create_user(display_name, email:)
    User.create!(email: email, password: "password123", display_name: display_name)
  end

  it "builds the slug from the display name" do
    user = create_user("Jane Doe", email: "jane@example.com")

    expect(user.slug).to eq("jane-doe")
  end

  it "adds -1, -2 when the slug is already taken" do
    first = create_user("Jane Doe", email: "jane1@example.com")
    second = create_user("Jane Doe", email: "jane2@example.com")
    third = create_user("Jane Doe", email: "jane3@example.com")

    expect([ first.slug, second.slug, third.slug ]).to eq(%w[jane-doe jane-doe-1 jane-doe-2])
  end

  it "keeps the slug when the user is renamed, so shared links don't break" do
    user = create_user("Jane Doe", email: "jane@example.com")

    user.update!(display_name: "Jane Smith")

    expect(user.reload.slug).to eq("jane-doe")
  end

  it "keeps a slug that was given on create" do
    user = User.create!(email: "jane@example.com", password: "password123",
                        display_name: "Jane Doe", slug: "custom-slug")

    expect(user.slug).to eq("custom-slug")
  end
end
