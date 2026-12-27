require "rails_helper"

RSpec.describe SavingsAlert do
  include ActiveSupport::Testing::TimeHelpers

  let(:user) { User.create!(email: "ana@example.com", password: "correct horse battery") }
  let(:home) { user.homes.create!(contracted_power_kva: "6.9", tariff_type: "flat", yearly_kwh: "2000") }
  let!(:rule) { home.create_alert_rule!(min_yearly_saving: "50") }
  let!(:cheap) { create_offer("ACME", flat_per_kwh: "0.15") }

  before do
    Rails.application.load_seed
    Contract.create!(home:, power_per_day: "0.4", flat_per_kwh: "0.2")
  end

  def create_offer(code, flat_per_kwh:)
    Supplier.create!(code:, name: code.capitalize).offers.create!(
      external_code: "#{code}_01", name: "Luz", indexed: false, new_customer_discount: false
    ).tap { |offer| create_price(offer, flat_per_kwh) }
  end

  def create_price(offer, flat_per_kwh)
    offer.prices.create!(
      contracted_power_kva: "6.9", tariff_type: :flat, power_per_day: "0.4", flat_per_kwh:, valid_from: Date.current
    )
  end

  def change_price(offer, flat_per_kwh) = offer.prices.current.sole.update!(flat_per_kwh:)
  def check = described_class.call(Home.find(home.id))
  def emails = ActionMailer::Base.deliveries

  it "emails the saving and records the alert" do
    expect(check).to have_attributes(offer: cheap, home:)
    # 2000 kWh at EUR 0.05 less, plus VAT
    expect(home.alerts.sole.yearly_saving).to be_between(106, 123)
    expect(emails.sole.to).to eq([ "ana@example.com" ])
  end

  it "respects the threshold, which counts as reached when equal" do
    saving = check.yearly_saving
    home.alerts.delete_all

    rule.update!(min_yearly_saving: saving + BigDecimal("0.01"))
    expect(check).to be_nil
    rule.update!(min_yearly_saving: saving)
    expect(check).to be_present
  end

  it "does not repeat an alert" do
    check

    expect { check }.not_to change { [ emails.size, Alert.count ] }
  end

  it "repeats an offer only when it saves at least EUR 10 more" do
    first = check
    change_price(cheap, "0.147") # about EUR 7 more
    expect(check).to be_nil
    change_price(cheap, "0.144") # about EUR 14 more in total
    expect(check.yearly_saving).to be >= first.yearly_saving + 10
  end

  it "announces another offer that becomes the cheapest, once" do
    check
    other = create_offer("BRISA", flat_per_kwh: "0.149")
    expect(check.offer).to eq(other)

    change_price(cheap, "0.148")
    expect(check).to be_nil
    change_price(other, "0.1475")
    expect(check).to be_nil
  end

  it "starts again with a new contract" do
    check
    travel 1.minute
    Contract.where(home:).delete_all
    Contract.create!(home:, power_per_day: "0.4", flat_per_kwh: "0.2")

    expect(check).to be_present
  end

  it "never suggests the offer the home already has" do
    home.contract.update!(offer: cheap)

    expect(check).to be_nil
  end

  it "sends nothing when alerts are off, or without a contract or offers" do
    rule.update!(active: false)
    expect(check).to be_nil

    rule.update!(active: true)
    cheap.prices.update_all(valid_to: Date.current)
    expect(check).to be_nil

    home.contract.destroy!
    expect(check).to be_nil
    expect(emails).to be_empty
  end

  it "records nothing when the email fails, so that a retry sends it" do
    allow_any_instance_of(Mail::Message).to receive(:deliver).and_raise(Errno::ECONNREFUSED)
    expect { check }.to raise_error(Errno::ECONNREFUSED)
    expect(Alert.count).to eq(0)

    allow_any_instance_of(Mail::Message).to receive(:deliver).and_call_original
    expect(check).to be_present
  end
end
