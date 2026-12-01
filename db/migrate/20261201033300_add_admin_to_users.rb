class AddAdminToUsers < ActiveRecord::Migration[8.1]
  def change
    # Admins are set only from the console; never add :admin to permitted params.
    add_column :users, :admin, :boolean, default: false, null: false
  end
end
