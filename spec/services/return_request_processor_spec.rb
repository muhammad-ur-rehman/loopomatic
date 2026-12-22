require "rails_helper"

RSpec.describe ReturnRequestProcessor do
  describe ".process" do
    before do
      Rule.delete_all
      allow(ExternalApiClient).to receive(:enrich)
    end

    it "applies matching rules and updates the record" do
      create(
        :rule,
        conditions: {
          "all" => [
            { "field" => "order_value_cents", "operator" => ">", "value" => 1000 },
            { "field" => "reason", "operator" => "=", "value" => "damaged" }
          ]
        },
        actions: { "set_decision" => "approved", "set_resolution" => "refund" }
      )

      return_request = create(
        :return_request,
        reason: "damaged",
        order_value_cents: 5000
      )

      described_class.process(return_request)

      expect(return_request.reload.decision).to eq("approved")
      expect(return_request.resolution).to eq("refund")
    end
  end
end
