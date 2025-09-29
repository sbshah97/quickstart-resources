#!/usr/bin/env ruby
# frozen_string_literal: true

require 'mcp'
require 'net/http'
require 'json'
require 'uri'

# Constants
NWS_API_BASE = "https://api.weather.gov"
USER_AGENT = "weather-app/1.0"

# Helper method for making NWS API requests
def make_nws_request(url)
  uri = URI(url)
  http = Net::HTTP.new(uri.host, uri.port)
  http.use_ssl = true
  
  request = Net::HTTP::Get.new(uri)
  request['User-Agent'] = USER_AGENT
  request['Accept'] = 'application/geo+json'
  
  begin
    response = http.request(request)
    return nil unless response.is_a?(Net::HTTPSuccess)
    JSON.parse(response.body)
  rescue StandardError => e
    $stderr.puts "Error making NWS request: #{e.message}"
    nil
  end
end

# Format alert data into readable string
def format_alert(feature)
  props = feature['properties']
  <<~ALERT
    Event: #{props['event'] || 'Unknown'}
    Area: #{props['areaDesc'] || 'Unknown'}
    Severity: #{props['severity'] || 'Unknown'}
    Description: #{props['description'] || 'No description available'}
    Instructions: #{props['instruction'] || 'No specific instructions provided'}
  ALERT
end

# Get alerts tool
class GetAlertsTool
  def self.name
    'get_alerts'
  end
  
  def self.description
    'Get weather alerts for a US state'
  end
  
  def self.input_schema
    {
      type: 'object',
      properties: {
        state: {
          type: 'string',
          description: 'Two-letter US state code (e.g. CA, NY)'
        }
      },
      required: ['state']
    }
  end
  
  def self.call(arguments, server_context)
    state = arguments['state']
    url = "#{NWS_API_BASE}/alerts/active/area/#{state}"
    data = make_nws_request(url)
    
    return "Unable to fetch alerts or no alerts found." unless data && data['features']
    
    if data['features'].empty?
      return "No active alerts for this state."
    end
    
    alerts = data['features'].map { |feature| format_alert(feature) }
    alerts.join("\n---\n")
  end
end

# Get forecast tool
class GetForecastTool
  def self.name
    'get_forecast'
  end
  
  def self.description
    'Get weather forecast for a location'
  end
  
  def self.input_schema
    {
      type: 'object',
      properties: {
        latitude: {
          type: 'number',
          description: 'Latitude of the location'
        },
        longitude: {
          type: 'number', 
          description: 'Longitude of the location'
        }
      },
      required: ['latitude', 'longitude']
    }
  end
  
  def self.call(arguments, server_context)
    latitude = arguments['latitude']
    longitude = arguments['longitude']
    
    # First get the forecast grid endpoint
    points_url = "#{NWS_API_BASE}/points/#{latitude},#{longitude}"
    points_data = make_nws_request(points_url)
    
    return "Unable to fetch forecast data for this location." unless points_data
    
    # Get the forecast URL from the points response
    forecast_url = points_data['properties']['forecast']
    forecast_data = make_nws_request(forecast_url)
    
    return "Unable to fetch detailed forecast." unless forecast_data
    
    # Format the periods into a readable forecast
    periods = forecast_data['properties']['periods']
    forecasts = periods.first(5).map do |period|
      <<~FORECAST
        #{period['name']}:
        Temperature: #{period['temperature']}°#{period['temperatureUnit']}
        Wind: #{period['windSpeed']} #{period['windDirection']}
        Forecast: #{period['detailedForecast']}
      FORECAST
    end
    
    forecasts.join("\n---\n")
  end
end

# Initialize and run the MCP server
def main
  server = MCP::Server.new(
    name: "weather",
    tools: [GetAlertsTool, GetForecastTool]
  )
  
  server.run
end

if __FILE__ == $0
  main
end