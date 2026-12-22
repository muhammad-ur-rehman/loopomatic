class ExternalApiClient
  COUNTRY_API_BASE = "https://api.worldbank.org/v2/country".freeze
  COUNTRY_CODE_PATTERN = /\A[A-Za-z]{2,3}\z/

  def self.enrich(return_request)
    new(return_request).enrich
  end

  def initialize(return_request)
    @return_request = return_request
    @metadata = (return_request.metadata || {}).with_indifferent_access
    @metadata_changed = false
  end

  def enrich
    enrich_country_data if country_code.present?
    enrich_risk_score

    return_request.update!(metadata: @metadata.to_h) if @metadata_changed
    @metadata
  end

  private

  attr_reader :return_request

  def country_code
    code = @metadata["country"].to_s.strip
    code if code.match?(COUNTRY_CODE_PATTERN)
  end

  def enrich_country_data
    response = fetch_country_data(country_code)
    return unless response

    @metadata[:country_data] = response
    @metadata_changed = true
  rescue StandardError => e
    Rails.logger.error("Failed to enrich country data: #{e.message}")
  end

  def enrich_risk_score
    risk_score = calculate_risk_score
    @metadata[:risk_score] = risk_score
    @metadata[:risk_level] = risk_level(risk_score)
    @metadata_changed = true
  end

  def calculate_risk_score
    score = 0.5
    order_value = return_request.order_value_cents.to_i

    if order_value > 10_000
      score += 0.2
    elsif order_value > 5_000
      score += 0.1
    end

    case return_request.reason
    when "damaged", "defective"
      score -= 0.1
    when "changed_mind"
      score += 0.1
    end

    [ [ score, 0.0 ].max, 1.0 ].min
  end

  def risk_level(score)
    case score
    when 0.0...0.3
      "low"
    when 0.3...0.7
      "medium"
    else
      "high"
    end
  end

  def fetch_country_data(code)
    encoded_code = ERB::Util.url_encode(code.to_s.upcase)
    url = "#{COUNTRY_API_BASE}/#{encoded_code}?format=json"
    response = HttpClient.get(url)

    return nil unless response.status == 200

    parse_country_payload(response.body)
  rescue StandardError => e
    Rails.logger.error("Country API error: #{e.message}")
    nil
  end

  def parse_country_payload(body)
    payload = JSON.parse(body)
    country = payload.is_a?(Array) ? payload[1]&.first : nil
    return nil unless country.is_a?(Hash) && country["name"].present?

    {
      name: country["name"],
      region: country.dig("region", "value").presence,
      capital: country["capitalCity"].presence,
      iso2: country["iso2Code"].presence,
      iso3: country["id"].presence
    }.compact
  end
end
