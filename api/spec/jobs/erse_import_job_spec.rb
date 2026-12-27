require "rails_helper"

RSpec.describe ErseImportJob do
  it "runs the daily import" do
    allow(Erse::Downloader).to receive(:call).and_return(erse_zip)

    expect { described_class.perform_now }.to change(ImportRun.succeeded, :count).by(1)
  end

  it "checks the homes with active alerts after an import, and only then" do
    ActiveJob::Base.queue_adapter = :test
    allow(Erse::Downloader).to receive(:call).and_return(erse_zip)
    user = User.create!(email: "ana@example.com", password: "correct horse battery")
    watched, paused, without_contract = Array.new(3) do
      user.homes.create!(contracted_power_kva: "6.9", tariff_type: "flat", yearly_kwh: "2000")
    end
    [ watched, paused ].each { |home| Contract.create!(home:, power_per_day: "0.4", flat_per_kwh: "0.2") }
    [ watched, without_contract ].each { |home| home.create_alert_rule!(min_yearly_saving: 50) }
    paused.create_alert_rule!(min_yearly_saving: 50, active: false)

    expect { described_class.perform_now }.to have_enqueued_job(SavingsAlertJob).once.with(watched)
    expect { described_class.perform_now }.not_to have_enqueued_job(SavingsAlertJob)
  end

  it "is scheduled several times a day, on Portuguese time" do
    tasks = Rails.application.config_for(:recurring, env: "production")
    task = SolidQueue::RecurringTask.from_configuration("import_offers", **tasks[:import_offers])

    expect(task).to be_valid
    first_run = Fugit.parse(task.schedule).next_time(Time.utc(2026, 7, 1)).to_utc_time
    expect(first_run).to eq(Time.utc(2026, 7, 1, 8))
  end
end
