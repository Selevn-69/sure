# Whether wealth stayed long enough above the nisab for zakat to be due.
#
# start_and_end: nisab on the first and last day. Only reaching zero restarts it.
# throughout: nisab every day. Any day below restarts it.
class Zakat::Hawl
  delegate :rule, :source, to: :@hawl_rule

  # totals: the wealth on every day of the zakat year, by date, oldest first.
  def initialize(madhhab:, totals:, nisab:)
    @hawl_rule = Zakat::Rulings.hawl(madhhab)
    @totals = totals
    @nisab = nisab
  end

  # The day the current hawl began, or nil while wealth is below the nisab.
  def starts_on
    return @starts_on if defined?(@starts_on)

    @starts_on = if totals.values.last >= nisab
      last_restart = totals.keys.reverse.find { |date| restarts?(totals[date]) }
      totals.keys.find { |date| (last_restart.nil? || date > last_restart) && totals[date] >= nisab }
    end
  end

  def complete?
    starts_on == totals.keys.first
  end

  def description
    I18n.t("zakat.hawl_rules.#{rule}")
  end

  private
    attr_reader :totals, :nisab

    def restarts?(total)
      rule == "start_and_end" ? total.zero? : total < nisab
    end
end
