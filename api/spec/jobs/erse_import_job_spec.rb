require "rails_helper"

RSpec.describe ErseImportJob do
  it "runs the daily import" do
    allow(Erse::Downloader).to receive(:call).and_return(erse_zip)

    expect { described_class.perform_now }.to change(ImportRun.succeeded, :count).by(1)
  end

  it "is scheduled several times a day, on Portuguese time" do
    tasks = Rails.application.config_for(:recurring, env: "production")
    task = SolidQueue::RecurringTask.from_configuration("import_offers", **tasks[:import_offers])

    expect(task).to be_valid
    first_run = Fugit.parse(task.schedule).next_time(Time.utc(2026, 7, 1)).to_utc_time
    expect(first_run).to eq(Time.utc(2026, 7, 1, 8))
  end
end
