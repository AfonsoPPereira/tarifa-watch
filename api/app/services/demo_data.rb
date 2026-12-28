# Invented offers and an account that is ready to use, to try the app without
# downloading from ERSE. The first real import withdraws these offers, because
# they are not in its file.
class DemoData
  Error = Class.new(StandardError)

  EMAIL = "demo@example.com"
  PASSWORD = "tarifa-watch-demo"

  # Prices are in euros without VAT. Energy is flat, peak, off-peak.
  OFFERS = [
    { supplier_code: "Luz do Bairro", name: "Digital", power: "0.27", energy: %w[0.1390 0.1690 0.0920], new_customer_discount: true, discount_per_year: "20" },
    { supplier_code: "Farol Energia", name: "Casa", power: "0.31", energy: %w[0.1420 0.1720 0.0940] },
    { supplier_code: "Vento Norte", name: "Cooperante", power: "0.29", energy: %w[0.1455 0.1750 0.0960], restricted: true, restrictions: "só para cooperantes" },
    { supplier_code: "Rio Claro", name: "Inverno", power: "0.33", energy: %w[0.1480 0.1790 0.0975], lasts: 60 },
    { supplier_code: "Serra Elétrica", name: "Assistência", power: "0.30", energy: %w[0.1500 0.1810 0.0990], mandatory_services_per_year: "36" },
    { supplier_code: "Energia da Foz", name: "Base", power: "0.38", energy: %w[0.1690 0.2010 0.1090] },
    { supplier_code: "Farol Energia", name: "Mercado", power: "0.31", energy: %w[0.1300 0.1600 0.0850], indexed: true }
  ].freeze
  # `power` above is the price per day of this contracted power.
  REFERENCE_POWER = BigDecimal("6.9")
  CURRENT_OFFER = "Energia da Foz: Base"

  def self.load = new.load

  def load
    raise Error, "Demo data has a public password, so it never goes to production." if Rails.env.production?

    Erse::Import.with_lock do
      raise Error, "This database already has offers. Demo data only goes into an empty one." if ::Offer.exists?

      Erse::CatalogUpdate.call(feed, on: Date.current)
      # Dated yesterday, so that a real import can still run today.
      ImportRun.create!(status: :succeeded, started_at: 1.day.ago, finished_at: 1.day.ago)
      create_account
    end
  end

  private

  def feed
    Erse::Feed.new(offers: OFFERS.map { |row| offer(row) }, prices: OFFERS.flat_map { |row| prices(row) })
  end

  def code(row) = "#{row[:supplier_code]}: #{row[:name]}"

  def offer(row)
    Erse::Offer.new(
      code: code(row), supplier_code: row[:supplier_code], name: row[:name], segment: :household, supply: :electricity,
      indexed: row.fetch(:indexed, false), new_customer_discount: row.fetch(:new_customer_discount, false),
      starts_on: nil, ends_on: row[:lasts] && Date.current + row[:lasts],
      restricted: row.fetch(:restricted, false), restrictions: row[:restrictions],
      mandatory_services_per_year: row.fetch(:mandatory_services_per_year, 0).to_d,
      discount_per_year: row.fetch(:discount_per_year, 0).to_d,
      power_discount: 0.to_d, energy_discount: 0.to_d, discount_per_kwh: 0.to_d
    )
  end

  def prices(row)
    flat, peak, off_peak = row[:energy].map(&:to_d)

    HomeDetails::POWERS.flat_map do |contracted_power_kva|
      power_per_day = (row[:power].to_d * contracted_power_kva / REFERENCE_POWER).round(4)
      { flat: { flat: }, two_period: { peak:, off_peak: } }.map do |tariff_type, energy_per_kwh|
        Erse::Price.new(offer_code: code(row), contracted_power_kva:, tariff_type:, power_per_day:, energy_per_kwh:)
      end
    end
  end

  def create_account
    user = User.create!(email: EMAIL, password: PASSWORD)
    home = user.homes.create!(contracted_power_kva: REFERENCE_POWER, tariff_type: "flat", yearly_kwh: "3500")
    Contract.from_offer(::Offer.find_by!(external_code: CURRENT_OFFER), home:).save!
    home.create_alert_rule!(min_yearly_saving: 50)
  end
end
