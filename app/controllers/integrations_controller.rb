class IntegrationsController < ApplicationController
  def vehicle_models
    make = params[:make]
    year = integer_param(:year)

    if make.blank? || year.nil?
      render_error("make and year parameters are required", status: :bad_request)
      return
    end

    models = VehicleModelsClient.fetch_models(make: make, year: year)

    render_success({
      make: make,
      year: year,
      models: models
    })
  end

  def discontinued_models
    make = params[:make]
    from_year = integer_param(:from_year)
    to_year = integer_param(:to_year)
    gap_years = integer_param(:gap_years) || DiscontinuedModelsCalculator::GAP_YEARS

    if make.blank? || from_year.nil? || to_year.nil?
      render_error("make, from_year, and to_year parameters are required", status: :bad_request)
      return
    end

    result = DiscontinuedModelsCalculator.calculate(
      make: make,
      from_year: from_year,
      to_year: to_year,
      gap_years: gap_years
    )

    render_success(result)
  rescue ArgumentError => e
    render_error(e.message, status: :bad_request)
  end

  private

  def integer_param(key)
    value = params[key]
    return nil if value.blank?

    Integer(value)
  rescue ArgumentError, TypeError
    nil
  end
end
