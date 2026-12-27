namespace :alerts do
  desc "Email the savings alerts that are due, as the daily import does"
  task send: :environment do
    puts "Sent #{Home.with_alerts.find_each.count { |home| SavingsAlert.call(home) }} alerts"
  end
end
