# Additive: creates or updates the demo content and never deletes anything.
# The data lives in lib/tasks/demo_data.rake, the same task production uses.
Rake::Task["demo_data"].invoke
