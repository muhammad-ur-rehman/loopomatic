module ApplicationHelper
  def metadata_field_value(return_request)
    return return_request.metadata_input if return_request.metadata_input.present?

    metadata = return_request.metadata
    return metadata if metadata.is_a?(String)
    return if metadata.blank?

    JSON.pretty_generate(metadata)
  end
end
