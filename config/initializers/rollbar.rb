# Emails me when production crashes. Rollbar is another company's service, so
# private data is removed first. error_reporting_spec.rb checks that.
Rollbar.configure do |config|
  config.access_token = ENV["ROLLBAR_ACCESS_TOKEN"]
  config.enabled = Rails.env.production?

  # Bots and old links cause these all day. None of them is a bug.
  config.exception_level_filters.merge!(
    "ActionController::RoutingError" => "ignore",
    "ActiveRecord::RecordNotFound" => "ignore",
    "ActionController::InvalidAuthenticityToken" => "ignore",
    "ActionController::BadRequest" => "ignore",
    "ActionController::UnknownFormat" => "ignore",
    "ActionController::UnknownHttpMethod" => "ignore",
    "ActionDispatch::Http::MimeNegotiation::InvalidType" => "ignore",
    "ActionDispatch::Http::Parameters::ParseError" => "ignore"
  )

  # Hide every value except these, so new form fields are private by default.
  config.scrub_fields = [ :scrub_all ]
  config.scrub_whitelist = [ :controller, :action, :id, :review_id, :slug, :job, :job_id ]

  # The settings above don't cover headers or error messages.
  config.transform = lambda do |options|
    data = options[:payload]["data"]
    data[:request]&.slice!(:method, :params, :request_id)

    traces = data[:body][:trace_chain] || [ data[:body][:trace] ].compact
    traces.each do |trace|
      message = trace[:exception][:message]
      trace[:exception][:message] = message.sub(/^DETAIL:.*/m, "").gsub(/\S+@\S+/, "[email]")
    end
  end
end
