# A Simple MCP Weather Server written in Ruby

See the [Quickstart](https://modelcontextprotocol.io/quickstart) tutorial for more information.

## Setup

Install dependencies:
```bash
bundle install
```

## Usage

Run the server:
```bash
ruby weather_server.rb
```

Or make it executable and run directly:
```bash
chmod +x weather_server.rb
./weather_server.rb
```

## Tools

This server provides two tools:

- **get_alerts(state)**: Get weather alerts for a US state (e.g., "CA", "NY")
- **get_forecast(latitude, longitude)**: Get weather forecast for a location

Both tools use the National Weather Service API to fetch real-time weather data.