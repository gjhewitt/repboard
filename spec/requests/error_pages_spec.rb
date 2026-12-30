require "rails_helper"

RSpec.describe "Error pages" do
  it "have one h1 each" do
    h1_counts = Rails.root.glob("public/*.html").to_h do |page|
      [ page.basename.to_s, Nokogiri::HTML(page.read).css("h1").size ]
    end

    expect(h1_counts).to eq(
      "400.html" => 1, "404.html" => 1, "406-unsupported-browser.html" => 1, "422.html" => 1, "500.html" => 1
    )
  end
end
