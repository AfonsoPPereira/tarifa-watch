require "rails_helper"

RSpec.describe AlertMailer do
  let(:offer) do
    Offer.new(
      supplier: Supplier.new(name: "Acme & Filhos"), name: "Luz", ends_on: Date.new(2027, 1, 31),
      new_customer_discount: true, restricted: true
    )
  end
  let(:email) do
    home = Home.new(user: User.new(email: "ana@example.com"), alert_rule: AlertRule.new(min_yearly_saving: 50))
    described_class.saving(
      alert: Alert.new(home:, offer:, yearly_saving: BigDecimal("1234.5")),
      entry: Tariffs::Ranking::Entry.new(offer:, tariff_type: "flat", cost: double(total: BigDecimal("600"))),
      current_cost: double(total: BigDecimal("1834.5"))
    )
  end

  it "explains the saving in Portuguese" do
    expect(email.subject).to eq("Pode poupar 1 234,50 € por ano em eletricidade")
    expect(email.body.decoded.force_encoding("UTF-8")).to include(
      "Acme & Filhos: Luz", "Contrato atual: 1 834,50 €", "Esta oferta: 600,00 €", "novos clientes",
      "condições de adesão", "até 31/01/2027", "a partir de 50,00 €", "http://localhost:5173"
    )
  end

  it "leaves out conditions that the offer does not have" do
    offer.assign_attributes(new_customer_discount: false, restricted: false, ends_on: nil)

    expect(email.body.decoded.force_encoding("UTF-8")).not_to match(/novos clientes|condições de adesão|aderir até/)
  end
end
