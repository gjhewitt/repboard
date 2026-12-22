# Rules for web addresses people type in, shared by Link#url and User#avatar_url.
module WebAddress
  # The hostname needs a dot, so "hello" fails, and can't contain @, so an email address fails.
  FORMAT = %r{\Ahttps?://[^\s/?#:@]+\.[^\s/?#:@]+(:\d+)?([/?#]\S*)?\z}i

  # People type "google.com". Add https:// unless there's already a scheme, like http: or mailto:.
  def self.clean(url)
    url = url.strip
    url.blank? || url.match?(/\A[a-z]+:/i) ? url : "https://#{url}"
  end
end
