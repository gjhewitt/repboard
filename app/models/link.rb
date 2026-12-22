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

  normalizes :url, with: ->(url) { WebAddress.clean(url) }

  validates :label, presence: true, length: { maximum: 50 }
  validates :url, presence: true,
                  format: { with: WebAddress::FORMAT,
                            message: "must be a web address, like https://example.com" }
end
