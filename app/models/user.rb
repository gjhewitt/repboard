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
class User < ApplicationRecord
  include Sluggable

  devise :database_authenticatable, :registerable,
         :recoverable, :rememberable, :validatable

  MAX_LINKS = 5

  validates :slug, uniqueness: true, allow_nil: true
  validates :display_name, presence: true, length: { maximum: 60 }
  validates :bio, length: { maximum: 500 }, allow_nil: true
  validate :links_within_limit
  # Only when it changes, so an old photo URL can't block a password change.
  validate :avatar_url_points_to_a_photo, if: :avatar_url_changed?

  # The site is https, so an http:// photo might not show. Links can stay http://.
  normalizes :avatar_url, with: ->(url) { WebAddress.clean(url).sub(/\Ahttp:/i, "https:") }
  # The bio box counts a line break as 1 character, but the browser sends 2 (\r\n).
  # Without this, a bio the box allows can be refused as too long.
  normalizes :bio, with: ->(bio) { bio.gsub("\r\n", "\n") }

  has_many :reviews_given, class_name: "Review", foreign_key: "reviewer_id", dependent: :destroy
  has_many :reviews_received, class_name: "Review", foreign_key: "reviewee_id", dependent: :destroy
  # Reviews a visitor can see: published and flagged. Flagging is a request, not a verdict, so flagged reviews stay public and still count in average_rating and review_count.
  has_many :public_reviews,
           -> { visible },
           class_name: "Review", foreign_key: :reviewee_id, inverse_of: :reviewee

  has_many :links, -> { order(:created_at, :id) }, dependent: :destroy
  accepts_nested_attributes_for :links, allow_destroy: true, reject_if: :all_blank
  scope :freelancers, -> { where(reviewable: true) }

  # Public demo logins. Their passwords are published, so they are read-only:
  # UserPolicy protects the accounts, ReviewPolicy the reviews. demo_data still resets them.
  DEMO_EMAILS = %w[demo@repboard.com client@repboard.com].freeze
  DEMO_PROFILE_SLUG = "demo".freeze

  def demo?
    DEMO_EMAILS.include?(email)
  end

  # demo@repboard.com plus the demo.freelancer.N accounts that demo_data creates.
  def demo_freelancer?
    reviewable? && (email == "demo@repboard.com" || email.match?(/\Ademo\.freelancer\.\d+@repboard\.com\z/))
  end

  # demo_data's accounts use @repboard.com, a domain I don't own. A reset link sent
  # there could reach a stranger, so none is ever made. If I buy the domain, revisit this.
  def send_reset_password_instructions
    super unless email.end_with?("@repboard.com")
  end

  # First letter of the first and last names, for people without a photo.
  # card_preview_controller.js has the same rule. Change both together.
  def initials
    names = display_name.split
    names = [ names.first, names.last ] if names.many?
    names.map { |name| name[0] }.join.upcase
  end

  def average_rating
    public_reviews.average(:stars)&.round(1)
  end

  def review_count
    public_reviews.count
  end

  private

  # Not `length: { maximum: }`: when links aren't loaded yet, that also counts
  # the ones being removed, so swapping a link at the limit would fail.
  def links_within_limit
    kept_links = links.reject(&:marked_for_destruction?)
    errors.add(:links, "are limited to #{MAX_LINKS}") if kept_links.size > MAX_LINKS
  end

  # A photo needs something after the domain. Without that, "me.jpg" would pass as https://me.jpg.
  def avatar_url_points_to_a_photo
    return if avatar_url.blank?
    return if avatar_url.match?(WebAddress::FORMAT) && avatar_url.match?(%r{\Ahttps://[^/]+/\S}i)

    errors.add(:avatar_url, "must be a link to a photo, like https://example.com/me.jpg")
  end
end
