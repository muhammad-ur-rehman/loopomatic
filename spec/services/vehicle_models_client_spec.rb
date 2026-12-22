require "rails_helper"

RSpec.describe VehicleModelsClient do
  describe ".fetch_models" do
    let(:response) do
      instance_double(
        Faraday::Response,
        status: 200,
        body: { "Results" => [ { "Model_ID" => 1, "Model_Name" => "Golf", "Make_ID" => 2, "Make_Name" => "VOLKSWAGEN" } ] }.to_json
      )
    end

    it "URI-escapes the make before calling NHTSA" do
      expect(HttpClient).to receive(:get) do |url|
        expect(url).to include("/make/Land%20Rover/")
        expect(url).to include("/modelyear/2018")
        response
      end

      models = described_class.fetch_models(make: "Land Rover", year: 2018)

      expect(models.first[:model_name]).to eq("Golf")
    end
  end
end
