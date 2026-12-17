# Devise's sign up, account edit and "Cancel my account" screens. Sign up works
# as Devise ships it. Changing or deleting an account asks UserPolicy first, so
# the public demo logins can't change their email or password, or delete themselves.
class Users::RegistrationsController < Devise::RegistrationsController
  before_action :authorize_account_change, only: [ :update, :destroy ]

  private

  def authorize_account_change
    authorize resource
  end
end
