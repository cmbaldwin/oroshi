# Buyer#commission_percentage was once multiplied straight into revenue
# (0.95 = keep 95%), while forms, seeds and factories already entered a
# percent (5 = 5% commission). It is now always a percent. Values strictly
# between 0 and 1 can only be old multipliers (nobody charges 0.95%), so
# convert them: 0.95 -> 5. 0 and anything >= 1 are left as percents.
class ConvertBuyerCommissionMultipliersToPercent < ActiveRecord::Migration[8.1]
  def up
    execute <<~SQL
      UPDATE oroshi_buyers
      SET commission_percentage = ROUND((1 - commission_percentage) * 100, 2)
      WHERE commission_percentage > 0 AND commission_percentage < 1
    SQL
  end

  def down
    raise ActiveRecord::IrreversibleMigration
  end
end
