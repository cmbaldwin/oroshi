# frozen_string_literal: true

require "test_helper"

class Oroshi::Documents::SupplyCheckTest < ActiveSupport::TestCase
  include PdfAssertions

  setup do
    @supply_date = create(:oroshi_supply_date, :with_supplies)
    @subregion_ids = Oroshi::SupplierOrganization.distinct.pluck(:subregion_id).map(&:to_s)
    @reception_time_ids = Oroshi::SupplyReceptionTime.pluck(:id)
  end

  %i[a4 b4].each do |paper|
    test "renders on #{paper}" do
      pdf = Oroshi::Documents::SupplyCheck.new(@supply_date.date, @subregion_ids, @reception_time_ids, paper: paper).render

      assert_pdf pdf
      assert_pdf_paper pdf, paper, :portrait
    end
  end

  test "builds one page per subregion and reception time with supplies" do
    data = Oroshi::Documents::SupplyCheck.new(@supply_date.date, @subregion_ids, @reception_time_ids).data

    assert_predicate data[:pages], :any?
    supplier = data[:pages].flat_map { |page| page[:organizations] }.flat_map { |org| org[:suppliers] }.first
    assert_includes supplier.keys, :buckets
  end
end
