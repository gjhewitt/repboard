# == Schema Information
#
# Table name: reviews
#
#  id          :bigint           not null, primary key
#  body        :text
#  flag_reason :string
#  flagged_at  :datetime
#  stars       :integer
#  status      :string           default("published"), not null
#  created_at  :datetime         not null
#  updated_at  :datetime         not null
#  reviewee_id :bigint           not null
#  reviewer_id :bigint           not null
#
# Indexes
#
#  index_reviews_on_reviewee_id                  (reviewee_id)
#  index_reviews_on_reviewer_id                  (reviewer_id)
#  index_reviews_on_reviewer_id_and_reviewee_id  (reviewer_id,reviewee_id) UNIQUE
#  index_reviews_on_status                       (status)
#
# Foreign Keys
#
#  fk_rails_...  (reviewee_id => users.id)
#  fk_rails_...  (reviewer_id => users.id)
#
class Review < ApplicationRecord
  scope :recent, -> { order(created_at: :desc) }
  scope :positive, -> { where("stars >= ?", 4) }
  scope :visible, -> { where(status: [ :published, :flagged ]) }
  belongs_to :reviewer, class_name: "User", counter_cache: :reviews_given_count
  belongs_to :reviewee, class_name: "User", counter_cache: :reviews_received_count

  enum :status, {
    published: "published",
    flagged: "flagged",
    hidden: "hidden"
  }, default: "published"

  enum :flag_reason, {
    not_a_client: "not_a_client",
    abusive: "abusive",
    personal_info: "personal_info",
    spam: "spam"
  }, prefix: true, validate: { allow_nil: true }

  validates :stars, presence: true, inclusion: { in: 1..5 }
  validates :body, presence: true, length: { minimum: 10, maximum: 1000 }
  validates :reviewer_id, uniqueness: { scope: :reviewee_id, message: "you have already reviewed this freelancer" }
  validates :flag_reason, presence: true, if: :flagged?

  validate :reviewer_must_be_a_client
  validate :reviewee_must_be_a_freelancer

  # Flag once, only while published. Withdrawing keeps flagged_at,
  # so a review can't be flagged again (no flag/withdraw/re-flag cycling).
  def flaggable?
    published? && flagged_at.nil?
  end

  def withdrawable?
    flagged?
  end

  def flag(reason)
    unless flaggable?
      errors.add(:base, "This review can't be flagged")
      return false
    end

    update(status: :flagged, flag_reason: reason, flagged_at: Time.current)
  end

  def withdraw_flag
    unless withdrawable?
      errors.add(:base, "Only a flagged review can be withdrawn")
      return false
    end

    update(status: :published)
  end

  # Admin decisions, only on a flagged review. Both keep flagged_at,
  # so the review can never be flagged again: the decision is final.
  def hide
    unless flagged?
      errors.add(:base, "Only a flagged review can be hidden")
      return false
    end

    update(status: :hidden)
  end

  def restore_from_flag
    unless flagged?
      errors.add(:base, "Only a flagged review can be restored")
      return false
    end

    update(status: :published)
  end

  private

  def reviewer_must_be_a_client
    return if reviewer.blank?
    errors.add(:base, "Only clients can leave reviews") if reviewer.reviewable?
  end

  def reviewee_must_be_a_freelancer
    return if reviewee.blank?
    errors.add(:base, "You can only review freelancer accounts") unless reviewee.reviewable?
  end
end
