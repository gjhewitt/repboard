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
class Link < ApplicationRecord
  belongs_to :user, counter_cache: true

  # People type "google.com". Add https:// unless there's already a scheme, like http: or mailto:.
  normalizes :url, with: ->(url) {
    url = url.strip
    url.blank? || url.match?(/\A[a-z]+:/i) ? url : "https://#{url}"
  }

  validates :label, presence: true, length: { maximum: 50 }
  # The hostname needs a dot, so "hello" fails, and can't contain @, so an email address fails.
  validates :url, presence: true,
                  format: { with: %r{\Ahttps?://[^\s/?#:@]+\.[^\s/?#:@]+(:\d+)?([/?#]\S*)?\z}i,
                            message: "must be a web address, like https://example.com" }
end
