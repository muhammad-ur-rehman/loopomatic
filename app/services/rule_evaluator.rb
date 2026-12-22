class RuleEvaluator
  ALLOWED_ATTRIBUTES = %w[
    order_id
    customer_id
    order_value_cents
    currency
    reason
    description
    decision
    resolution
  ].freeze

  ALLOWED_JSON_ATTRIBUTES = %w[
    ai_classification
    metadata
  ].freeze

  def self.evaluate(return_request, rule)
    new(return_request, rule).evaluate
  end

  def initialize(return_request, rule)
    @return_request = return_request
    @rule = rule
    @conditions = rule.conditions || {}
    @actions = rule.actions || {}
  end

  def evaluate
    return false unless matches_conditions?

    apply_actions
    true
  rescue ArgumentError, ActiveRecord::RecordInvalid => e
    Rails.logger.error("Failed to apply actions for rule #{rule.id}: #{e.message}")
    raise
  end

  private

  attr_reader :return_request, :rule, :conditions, :actions

  def matches_conditions?
    return true if conditions.empty?

    if conditions.key?("all")
      evaluate_all_conditions(conditions["all"])
    elsif conditions.key?("any")
      evaluate_any_conditions(conditions["any"])
    else
      evaluate_all_conditions([ conditions ])
    end
  end

  def evaluate_all_conditions(condition_list)
    Array(condition_list).all? { |condition| evaluate_condition(condition) }
  end

  def evaluate_any_conditions(condition_list)
    Array(condition_list).any? { |condition| evaluate_condition(condition) }
  end

  def evaluate_condition(condition)
    field = condition["field"]
    operator = condition["operator"]
    value = condition["value"]

    return false if field.nil? || operator.nil?

    field_value = field_value_for(field)

    case operator
    when "="
      field_value == value
    when ">"
      field_value.to_f > value.to_f
    when "<"
      field_value.to_f < value.to_f
    when ">="
      field_value.to_f >= value.to_f
    when "<="
      field_value.to_f <= value.to_f
    when "!="
      field_value != value
    when "includes", "contains"
      field_value.to_s.include?(value.to_s)
    else
      false
    end
  end

  def field_value_for(field_path)
    parts = field_path.to_s.split(".")
    root = parts.shift
    return nil if root.blank?

    value = read_root_value(root)
    return nil if value.nil? && parts.any?

    parts.each do |part|
      return nil unless value.is_a?(Hash)

      value = value[part] || value[part.to_sym]
    end

    value
  end

  def read_root_value(root)
    if ALLOWED_JSON_ATTRIBUTES.include?(root)
      json_value = return_request.read_attribute(root)
      json_value.is_a?(Hash) ? json_value.with_indifferent_access : json_value
    elsif ALLOWED_ATTRIBUTES.include?(root)
      return_request.read_attribute(root)
    end
  end

  def apply_actions
    attributes = {}

    attributes[:decision] = actions["set_decision"] if actions.key?("set_decision")
    attributes[:resolution] = actions["set_resolution"] if actions.key?("set_resolution")

    if actions.key?("set_metadata")
      existing_metadata = (return_request.metadata || {}).with_indifferent_access
      attributes[:metadata] = existing_metadata.merge(actions["set_metadata"]).to_h
    end

    return if attributes.empty?

    return_request.update!(attributes)
  end
end
