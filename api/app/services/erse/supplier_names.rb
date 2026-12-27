module Erse
  # The file only has supplier codes. Names were checked against the websites
  # and contacts that each supplier lists in the same file.
  module SupplierNames
    ALL = {
      "ALFAENERGIA" => "Alfa Energia",
      "AUDAX" => "Audax",
      "COOP" => "Coopérnico",
      "EDPC" => "EDP Comercial",
      "END" => "Endesa",
      "ENIPLENITUDE" => "Plenitude",
      "EZUENERGIA" => "EZU Energia",
      "GALP" => "Galp",
      "GOLD" => "Goldenergy",
      "IBD" => "Iberdrola",
      "JAFPLUS" => "JAF Plus",
      "LOGICA" => "Logica Energy",
      "LUZBOA" => "Luzboa",
      "LUZIGAS" => "Luzigás",
      "MEOENERGIA" => "MEO Energia",
      "NABALIAENERGIA" => "Nabalia Energia",
      "NOSSAENERGIA" => "Nossa Energia",
      "OENEO" => "Oeneo",
      "PORTULOGOS" => "Portulogos",
      "REPSOL" => "Repsol",
      "TUR" => "SU Eletricidade",
      "YESENERGY" => "Yes Energy"
    }.freeze

    # A new supplier shows its code until it is added here.
    def self.for(code) = ALL.fetch(code, code)
  end
end
