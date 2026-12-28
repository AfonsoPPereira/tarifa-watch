namespace :demo do
  desc "Fill an empty database with invented offers and an account to try the app"
  task load: :environment do
    DemoData.load
    puts "Demo data loaded. Log in with #{DemoData::EMAIL} and the password #{DemoData::PASSWORD}"
  rescue DemoData::Error => error
    abort error.message
  end
end
