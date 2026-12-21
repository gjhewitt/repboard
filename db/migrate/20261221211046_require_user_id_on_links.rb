class RequireUserIdOnLinks < ActiveRecord::Migration[8.1]
  def change
    # Link belongs_to :user already requires one; this makes the database agree.
    change_column_null :links, :user_id, false
  end
end
