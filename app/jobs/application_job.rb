class ApplicationJob < ActiveJob::Base
  # A failed job shows no error page, so tell Rollbar. If a job adds retry_on or
  # discard_on, that handles the error first: call Rollbar.error in its block.
  include Rollbar::ActiveJob

  # Automatically retry jobs that encountered a deadlock
  # retry_on ActiveRecord::Deadlocked

  # Most jobs are safe to ignore if the underlying records are no longer available
  # discard_on ActiveJob::DeserializationError
end
