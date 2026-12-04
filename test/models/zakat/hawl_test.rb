require "test_helper"

class Zakat::HawlTest < ActiveSupport::TestCase
  START = Date.new(2026, 1, 1)

  test "Hanafis need nisab at the start and end" do
    assert_hawl START, "hanafi", [ 100, 1, 100 ]
    assert_hawl START + 1, "hanafi", [ 99, 100, 100 ]
    assert_hawl nil, "hanafi", [ 100, 100, 99 ]
  end

  test "reaching zero restarts the Hanafi hawl once back at nisab" do
    assert_hawl START + 3, "hanafi", [ 100, 0, 50, 100, 100 ]
  end

  test "the others need nisab every day" do
    %w[maliki shafii hanbali].each do |madhhab|
      assert_hawl START, madhhab, [ 100, 100, 100 ]
      assert_hawl START + 2, madhhab, [ 100, 99, 100, 100 ]
      assert_hawl START + 4, madhhab, [ 100, 99, 100, 99, 100 ]
      assert_hawl nil, madhhab, [ 100, 100, 99 ]
    end
  end

  private
    def assert_hawl(starts_on, madhhab, amounts)
      totals = amounts.each_with_index.to_h { |amount, day| [ START + day, amount ] }
      hawl = Zakat::Hawl.new(madhhab: madhhab, totals: totals, nisab: 100)

      starts_on.nil? ? assert_nil(hawl.starts_on) : assert_equal(starts_on, hawl.starts_on, "#{madhhab} #{amounts}")
      assert_equal starts_on == START, hawl.complete?
    end
end
