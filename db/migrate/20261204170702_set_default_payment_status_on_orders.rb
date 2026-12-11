class SetDefaultPaymentStatusOnOrders < ActiveRecord::Migration[7.2]
  def change
    change_column_default :orders, :payment_status, from: nil, to: "unpaid"
    add_index :orders, :stripe_session_id, unique: true
  end
end
