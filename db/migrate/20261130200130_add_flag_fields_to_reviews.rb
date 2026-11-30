class AddFlagFieldsToReviews < ActiveRecord::Migration[8.1]
  def change
    add_column :reviews, :flag_reason, :string
    add_column :reviews, :flagged_at, :datetime
  end
end
