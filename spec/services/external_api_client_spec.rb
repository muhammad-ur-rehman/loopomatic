require "rails_helper"

RSpec.describe ExternalApiClient do
  describe ".enrich" do
    let(:return_request) { create(:return_request, metadata: { "country" => "DE" }, order_value_cents: 12_000) }
    let(:response_body) do
      [
        { "page" => 1 },
        [
          {
            "id" => "DEU",
            "iso2Code" => "DE",
            "name" => "Germany",
            "region" => { "value" => "Europe & Central Asia" },
            "capitalCity" => "Berlin"
          }
        ]
      ].to_json
    end
    let(:response) { instance_double(Faraday::Response, status: 200, body: response_body) }

    it "stores country data from the World Bank API" do
      allow(HttpClient).to receive(:get).and_return(response)

      described_class.enrich(return_request)

      country_data = return_request.reload.metadata["country_data"]
      expect(country_data["name"]).to eq("Germany")
      expect(country_data["region"]).to eq("Europe & Central Asia")
      expect(return_request.metadata["risk_score"]).to be_present
    end

    it "still records a risk score when the country lookup fails" do
      allow(HttpClient).to receive(:get).and_raise(Faraday::TimeoutError)

      described_class.enrich(return_request)

      expect(return_request.reload.metadata["country_data"]).to be_nil
      expect(return_request.metadata["risk_level"]).to be_present
    end
  end
end
