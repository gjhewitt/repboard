# Devise's "Forgot your password?" screens. If the email can't be sent, the visitor sees
# the same message as always. A crash would only happen for emails that have an account,
# so it would show who has one. The Rollbar gem reports mail errors by itself.
class Users::PasswordsController < Devise::PasswordsController
  # Resend said no, or never answered. Its gem uses HTTParty for the request.
  EMAIL_ERRORS = [ Resend::Error, *HTTParty::COMMON_NETWORK_ERRORS ].freeze

  def create
    super
  rescue *EMAIL_ERRORS
    set_flash_message! :notice, :send_paranoid_instructions
    redirect_to new_session_path(resource_name), status: :see_other
  end
end
