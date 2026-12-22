module ReturnRequestParams
  extend ActiveSupport::Concern

  private

  attr_reader :metadata_parse_error, :raw_metadata

  def parsed_return_request_params
    attributes = return_request_params.to_h.with_indifferent_access
    @raw_metadata = attributes[:metadata]
    attributes[:metadata] = parse_metadata(attributes[:metadata])
    attributes
  end

  def parse_metadata(metadata)
    @metadata_parse_error = nil

    case metadata
    when nil, ""
      {}
    when Hash
      metadata
    when ActionController::Parameters
      metadata.to_unsafe_h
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

  def success_payload_for(return_request)
    {
      return_request: return_request,
      message: "Return request processing has been queued. Check back shortly for AI decision."
    }
  end

  def respond_with_request_errors(record)
    respond_to do |format|
      format.json { render_error(record.errors.full_messages, status: :unprocessable_content) }
      format.html { render :new, status: :unprocessable_content }
    end
  end
end
