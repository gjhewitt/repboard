class RemovePositionFromLinks < ActiveRecord::Migration[8.1]
  def change
    remove_column :links, :position, :integer
  end
end
