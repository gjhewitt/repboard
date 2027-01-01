# Devise's sign up, account edit and "Delete my account" screens. Sign up works
# as Devise ships it. Changing or deleting an account asks UserPolicy first, so
# the public demo logins can't change their email or password, or delete themselves.
class Users::RegistrationsController < Devise::RegistrationsController
  before_action :authorize_account_change, only: [ :update, :destroy ]

  private

  def authorize_account_change
    authorize resource
  end

  # Stay on Account after a change, like Settings does. Devise would go to the home page.
  def after_update_path_for(_resource)
    edit_user_registration_path
  end
end
