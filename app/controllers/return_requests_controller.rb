class ReturnRequestsController < ApplicationController
  before_action :set_return_request, only: :show

  def index
    @return_requests = ReturnRequest.order(created_at: :desc)

    respond_to do |format|
      format.json { render json: @return_requests }
      format.html
    end
  end

  def show
    respond_to do |format|
      format.json { render json: @return_request }
      format.html
    end
  end

  def new
    @return_request = ReturnRequest.new
  end

  def create
    attributes = return_request_attributes
    @return_request = ReturnRequest.new(attributes)
    @return_request.metadata_input = raw_metadata if raw_metadata.present?
    @return_request.errors.add(:metadata, metadata_parse_error) if metadata_parse_error

    if metadata_parse_error.nil? && @return_request.save
      ReturnRequestProcessorJob.perform_later(@return_request.id)
      respond_to do |format|
        format.json do
          render json: {
            return_request: @return_request,
            message: "Return request processing has been queued. Check back shortly for AI decision."
          }, status: :accepted
        end
        format.html { redirect_to @return_request, notice: "Return request created. Processing has been queued and may take a moment." }
      end
    else
      respond_to do |format|
        format.json { render_error(@return_request.errors.full_messages, status: :unprocessable_content) }
        format.html { render :new, status: :unprocessable_content }
      end
    end
  end

  private

  attr_reader :metadata_parse_error, :raw_metadata

  def set_return_request
    @return_request = ReturnRequest.find(params[:id])
  end

  def return_request_params
    params.require(:return_request).permit(
      :order_id,
      :customer_id,
      :order_value_cents,
      :currency,
      :reason,
      :description,
      :metadata,
      metadata: {}
    )
  end

  def return_request_attributes
    attributes = return_request_params.to_h
    @raw_metadata = attributes["metadata"]
    attributes["metadata"] = parse_metadata(@raw_metadata)
    attributes
  end

  def parse_metadata(metadata)
    @metadata_parse_error = nil

    case metadata
    when nil, ""
      {}
    when Hash
      metadata
    when String
      parse_metadata_json(metadata)
    else
      @metadata_parse_error = "must be a JSON object"
      {}
    end
  end

  def parse_metadata_json(metadata)
    parsed = JSON.parse(metadata)
    return parsed if parsed.is_a?(Hash)

    @metadata_parse_error = "must be a JSON object"
    {}
  rescue JSON::ParserError
    @metadata_parse_error = "must be valid JSON"
    {}
  end
end
