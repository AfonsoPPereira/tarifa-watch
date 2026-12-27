class ErseImportJob < ApplicationJob
  def perform
    run = Erse::Import.daily
    return unless run

    # Also when the file is unchanged: offers start and end on fixed dates.
    Home.with_alerts.find_each { |home| SavingsAlertJob.perform_later(home) }
  end
end
