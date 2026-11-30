module ReviewsHelper
  def flag_reason_options
    Review.flag_reasons.keys.map { |reason| [ reason.humanize, reason ] }
  end
end
