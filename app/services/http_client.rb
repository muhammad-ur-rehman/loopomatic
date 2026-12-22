class HttpClient
  OPEN_TIMEOUT = 3
  READ_TIMEOUT = 8

  def self.get(url, headers: {})
    connection.get(url) do |request|
      request.headers.update(headers)
    end
  end

  def self.connection
    @connection ||= Faraday.new do |faraday|
      faraday.options.open_timeout = OPEN_TIMEOUT
      faraday.options.timeout = READ_TIMEOUT
      faraday.adapter Faraday.default_adapter
    end
  end
end
