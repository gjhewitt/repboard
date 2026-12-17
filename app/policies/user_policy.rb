# Who may change or delete an account. The demo logins are public, so nobody
# signed in as one may change its email, password or settings, or delete it.
class UserPolicy < ApplicationPolicy
  def update?
    own_account? && !record.demo?
  end

  def destroy?
    update?
  end

  private

  def own_account?
    user.present? && user == record
  end
end
