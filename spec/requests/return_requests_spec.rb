require "rails_helper"

RSpec.describe "Return requests", type: :request do
  let(:base_attributes) do
    {
      order_id: "ORD-2001",
      customer_id: "CUST-123",
      order_value_cents: 15_000,
      currency: "EUR",
      reason: "damaged",
      description: "Broken motor unit"
    }
  end

  describe "POST /return_requests" do
    it "persists metadata from a JSON payload" do
      expect {
        post return_requests_path,
             params: { return_request: base_attributes.merge(metadata: { country: "DE", channel: "online_store" }) },
             as: :json
      }.to change(ReturnRequest, :count).by(1)

      expect(response).to have_http_status(:accepted)
      expect(ReturnRequest.last.metadata).to include("country" => "DE", "channel" => "online_store")
      expect(ReturnRequestProcessorJob).to have_been_enqueued.with(ReturnRequest.last.id)
    end

    it "persists metadata submitted as a JSON string from the HTML form" do
      expect {
        post return_requests_path,
             params: { return_request: base_attributes.merge(metadata: '{"country":"DE"}') },
             headers: { "Accept" => "text/html" }
      }.to change(ReturnRequest, :count).by(1)

      expect(response).to redirect_to(return_request_path(ReturnRequest.last))
      expect(ReturnRequest.last.metadata).to include("country" => "DE")
    end

    it "re-renders the HTML form when metadata is not valid JSON" do
      expect {
        post return_requests_path,
             params: { return_request: base_attributes.merge(metadata: "{not-json") },
             headers: { "Accept" => "text/html" }
      }.not_to change(ReturnRequest, :count)

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include("Metadata must be valid JSON")
      expect(response.body).to include("{not-json")
      expect(response.media_type).to eq("text/html")
    end

    it "returns JSON errors for invalid JSON API requests" do
      post return_requests_path,
           params: { return_request: base_attributes.merge(order_id: "") },
           as: :json

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.parsed_body["error"]).to be_present
    end
  end

  describe "GET /return_requests/:id" do
    it "returns a JSON 404 for unknown records" do
      get return_request_path(0), as: :json

      expect(response).to have_http_status(:not_found)
      expect(response.parsed_body["error"]).to be_present
    end

    it "returns an HTML 404 for unknown records" do
      get return_request_path(0), headers: { "Accept" => "text/html" }

      expect(response).to have_http_status(:not_found)
      expect(response.media_type).to eq("text/plain")
      expect(response.body).to eq("Not found")
    end
  end
end
