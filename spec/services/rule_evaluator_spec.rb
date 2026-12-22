require "rails_helper"

RSpec.describe RuleEvaluator do
  let(:return_request) do
    create(
      :return_request,
      order_value_cents: 12_000,
      ai_classification: { "category" => "defect_item" }
    )
  end

  describe ".evaluate" do
    it "applies actions when all conditions match" do
      rule = create(
        :rule,
        conditions: {
          "all" => [
            { "field" => "order_value_cents", "operator" => ">", "value" => 10_000 },
            { "field" => "ai_classification.category", "operator" => "=", "value" => "defect_item" }
          ]
        },
        actions: { "set_decision" => "approved", "set_resolution" => "refund" }
      )

      result = described_class.evaluate(return_request, rule)

      expect(result).to be(true)
      expect(return_request.reload.decision).to eq("approved")
      expect(return_request.reload.resolution).to eq("refund")
    end

    it "returns false when conditions fail" do
      rule = create(:rule, conditions: { "all" => [ { "field" => "order_value_cents", "operator" => "<", "value" => 100 } ] })

      result = described_class.evaluate(return_request, rule)

      expect(result).to be(false)
      expect(return_request.reload.decision).to eq("pending")
    end

    it "ignores field paths that are not on the allowlist" do
      rule = create(
        :rule,
        conditions: { "all" => [ { "field" => "destroy", "operator" => "=", "value" => return_request.id } ] },
        actions: { "set_decision" => "approved" }
      )

      result = described_class.evaluate(return_request, rule)

      expect(result).to be(false)
      expect(return_request.reload.decision).to eq("pending")
      expect(ReturnRequest.exists?(return_request.id)).to be(true)
    end

    it "applies decision and resolution in a single update" do
      rule = create(
        :rule,
        conditions: { "all" => [ { "field" => "order_value_cents", "operator" => ">", "value" => 10_000 } ] },
        actions: { "set_decision" => "approved", "set_resolution" => "not_a_resolution" }
      )

      expect {
        described_class.evaluate(return_request, rule)
      }.to raise_error(ArgumentError)

      return_request.reload
      expect(return_request.decision).to eq("pending")
      expect(return_request.resolution).to eq("none")
    end
  end
end
