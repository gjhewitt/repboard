require "rails_helper"
require "rake"

RSpec.describe "sample_data rake task" do
  before(:all) do
    Rails.application.load_tasks unless Rake::Task.task_defined?("sample_data")
  end

  def run_task
    Rake::Task["sample_data"].reenable
    Rake::Task["sample_data"].invoke
  end

  def pretend_database_host_is(host)
    allow(ActiveRecord::Base.connection_db_config).to receive(:host).and_return(host)
  end

  [ "db.example.supabase.com", "localhost.example.com" ].each do |host|
    it "refuses to run and deletes nothing when the host is #{host}" do
      user = User.create!(email: "real.client@example.com", password: "password123",
                          display_name: "Real Client", reviewable: false)
      pretend_database_host_is(host)

      expect {
        expect { run_task }.to raise_error(SystemExit)
      }.to output(/Refusing to run sample_data/).to_stderr

      expect(User.exists?(user.id)).to be(true)
    end
  end

  # Stops at the first delete: proves the guard let the task through
  # without running the rest (Faker isn't loaded in test).
  [ nil, "localhost", "127.0.0.1" ].each do |host|
    it "gets past the guard when the host is #{host.inspect}" do
      pretend_database_host_is(host)
      allow(Review).to receive(:destroy_all).and_throw(:reached_the_wipe)

      expect {
        expect { run_task }.to throw_symbol(:reached_the_wipe)
      }.to output(/Wiping existing data/).to_stdout
    end
  end
end
