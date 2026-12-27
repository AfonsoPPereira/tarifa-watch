require "rails_helper"

RSpec.describe SavingsAlertJob do
  it "tries again later when the email cannot be sent" do
    ActiveJob::Base.queue_adapter = :test
    user = User.create!(email: "ana@example.com", password: "correct horse battery")
    home = user.homes.create!(contracted_power_kva: "6.9", tariff_type: "flat", yearly_kwh: "2000")
    allow(SavingsAlert).to receive(:call).and_raise(Errno::ECONNREFUSED)

    expect { described_class.perform_now(home) }.to have_enqueued_job(described_class).with(home)
  end
end
