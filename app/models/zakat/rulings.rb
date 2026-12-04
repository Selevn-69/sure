# Reads the rulings matrix in config/zakat_rulings.yml.
module Zakat::Rulings
  MADHHABS = %w[hanafi maliki shafii hanbali].freeze
  TREATMENTS = %w[count exempt deduct flag].freeze

  CONFIG = YAML.safe_load_file(Rails.root.join("config", "zakat_rulings.yml")).freeze
  CATEGORIES = CONFIG["rulings"].keys.freeze

  Ruling = Data.define(:treatment, :source)
  HawlRule = Data.define(:rule, :source)

  # Raises KeyError for an unknown category or madhhab, so a typo can't silently
  # drop an account from the calculation.
  def self.find(category:, madhhab:)
    row = CONFIG["rulings"].fetch(category.to_s).fetch(madhhab.to_s)

    Ruling.new(treatment: row.fetch("treatment"), source: CONFIG["sources"].fetch(row.fetch("source")))
  end

  def self.hawl(madhhab)
    row = CONFIG["hawl_rules"].fetch(madhhab)

    HawlRule.new(rule: row.fetch("rule"), source: CONFIG["sources"].fetch(row.fetch("source")))
  end

  # nil until the user has picked a madhhab.
  def self.default_nisab_metal(madhhab)
    CONFIG["default_nisab_metals"].dig(madhhab, "metal")
  end
end
