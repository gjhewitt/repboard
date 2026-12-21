# == Schema Information
#
# Table name: links
#
#  id         :bigint           not null, primary key
#  label      :string
#  position   :integer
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
end
