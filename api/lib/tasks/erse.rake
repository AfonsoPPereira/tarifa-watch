namespace :erse do
  desc "Import the current ERSE offers, at most once a day. Pass a path to import a local zip instead"
  task :import, [ :path ] => :environment do |_task, args|
    run = args.path ? Erse::Import.from_file(args.path) : Erse::Import.daily

    if run.nil?
      puts "Skipped: an import already started today"
    elsif run.unchanged?
      puts "Nothing to do: this file is already imported"
    else
      puts "Imported #{run.offers_count} offers and #{run.prices_count} prices"
    end
  end
end
