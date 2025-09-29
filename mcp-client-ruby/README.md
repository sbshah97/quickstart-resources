# An LLM-Powered Chatbot MCP Client written in Ruby

See the [Building MCP clients](https://modelcontextprotocol.io/tutorials/building-a-client) tutorial for more information.

## Setup

1. Install dependencies:
```bash
bundle install
```

2. Set up environment variables:
```bash
cp .env.example .env
# Edit .env and add your ANTHROPIC_API_KEY
```

## Usage

Run the client with a path to an MCP server script:
```bash
ruby client.rb /path/to/server.rb
ruby client.rb /path/to/server.py
ruby client.rb /path/to/server.js
```

For example, to connect to the Ruby weather server:
```bash
ruby client.rb ../weather-server-ruby/weather_server.rb
```

## Features

- Connects to MCP servers via stdio transport
- Supports Ruby, Python, and JavaScript/TypeScript servers
- Integrates with Anthropic's Claude for LLM processing
- Interactive chat loop for natural language queries
- Automatic tool discovery and execution

## Example Queries

Once connected to the weather server, try:
- "What are the weather alerts in California?"
- "Get me the forecast for latitude 37.7749, longitude -122.4194"