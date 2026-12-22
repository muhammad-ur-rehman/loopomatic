class TightenReturnRequestsAndRulesSchema < ActiveRecord::Migration[8.1]
  def up
    execute <<~SQL.squish
      UPDATE return_requests SET decision = 'pending' WHERE decision IS NULL OR decision = '';
      UPDATE return_requests SET resolution = 'none' WHERE resolution IS NULL OR resolution = '';
      UPDATE return_requests SET metadata = '{}'::jsonb WHERE metadata IS NULL;
      UPDATE return_requests SET order_id = 'UNKNOWN' WHERE order_id IS NULL;
      UPDATE return_requests SET customer_id = 'UNKNOWN' WHERE customer_id IS NULL;
      UPDATE return_requests SET currency = 'EUR' WHERE currency IS NULL;
      UPDATE return_requests SET reason = 'other' WHERE reason IS NULL;
      UPDATE return_requests SET description = '' WHERE description IS NULL;
      UPDATE return_requests SET order_value_cents = 1 WHERE order_value_cents IS NULL OR order_value_cents <= 0;
      UPDATE rules SET name = CONCAT('Rule ', id) WHERE name IS NULL OR name = '';
      UPDATE rules SET priority = 0 WHERE priority IS NULL;
      UPDATE rules SET active = TRUE WHERE active IS NULL;
      UPDATE rules SET conditions = '{}'::jsonb WHERE conditions IS NULL;
      UPDATE rules SET actions = '{}'::jsonb WHERE actions IS NULL;
    SQL

    change_column_null :return_requests, :order_id, false
    change_column_null :return_requests, :customer_id, false
    change_column_null :return_requests, :order_value_cents, false
    change_column_null :return_requests, :currency, false
    change_column_null :return_requests, :reason, false
    change_column_null :return_requests, :description, false
    change_column_default :return_requests, :decision, from: nil, to: "pending"
    change_column_null :return_requests, :decision, false
    change_column_default :return_requests, :resolution, from: nil, to: "none"
    change_column_null :return_requests, :resolution, false
    change_column_default :return_requests, :metadata, from: nil, to: {}
    change_column_null :return_requests, :metadata, false

    add_index :return_requests, :order_id
    add_index :return_requests, :customer_id
    add_index :return_requests, :decision
    add_index :return_requests, :created_at

    change_column_null :rules, :name, false
    change_column_null :rules, :priority, false
    change_column_default :rules, :active, from: nil, to: true
    change_column_null :rules, :active, false
    change_column_default :rules, :conditions, from: nil, to: {}
    change_column_null :rules, :conditions, false
    change_column_default :rules, :actions, from: nil, to: {}
    change_column_null :rules, :actions, false

    add_index :rules, :name, unique: true
    add_index :rules, [ :active, :priority ]
  end

  def down
    remove_index :rules, [ :active, :priority ]
    remove_index :rules, :name

    change_column_null :rules, :actions, true
    change_column_default :rules, :actions, from: {}, to: nil
    change_column_null :rules, :conditions, true
    change_column_default :rules, :conditions, from: {}, to: nil
    change_column_null :rules, :active, true
    change_column_default :rules, :active, from: true, to: nil
    change_column_null :rules, :priority, true
    change_column_null :rules, :name, true

    remove_index :return_requests, :created_at
    remove_index :return_requests, :decision
    remove_index :return_requests, :customer_id
    remove_index :return_requests, :order_id

    change_column_null :return_requests, :metadata, true
    change_column_default :return_requests, :metadata, from: {}, to: nil
    change_column_null :return_requests, :resolution, true
    change_column_default :return_requests, :resolution, from: "none", to: nil
    change_column_null :return_requests, :decision, true
    change_column_default :return_requests, :decision, from: "pending", to: nil
    change_column_null :return_requests, :description, true
    change_column_null :return_requests, :reason, true
    change_column_null :return_requests, :currency, true
    change_column_null :return_requests, :order_value_cents, true
    change_column_null :return_requests, :customer_id, true
    change_column_null :return_requests, :order_id, true
  end
end
