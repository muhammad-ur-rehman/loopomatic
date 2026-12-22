class ApplicationController < ActionController::Base
  protect_from_forgery with: :exception, if: -> { request.format.html? }

  rescue_from ActiveRecord::RecordNotFound, with: :not_found

  private

  def render_error(message, status: :bad_request, details: nil)
    payload = { error: message }
    payload[:details] = details if details
    render json: payload, status: status
  end

  def not_found(exception)
    respond_to do |format|
      format.html { render plain: "Not found", status: :not_found, content_type: "text/plain" }
      format.json { render_error(exception.message, status: :not_found) }
    end
  end
end
