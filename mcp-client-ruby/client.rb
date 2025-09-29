#!/usr/bin/env ruby
# frozen_string_literal: true

require 'mcp'
require 'net/http'
require 'json'
require 'uri'
require 'dotenv'

# Load environment variables from .env file
Dotenv.load

class MCPClient
  def initialize
    @anthropic_api_key = ENV['ANTHROPIC_API_KEY']
    raise "ANTHROPIC_API_KEY is not set" unless @anthropic_api_key
    
    @session = nil
    @available_tools = []
  end
  
  def connect_to_server(server_script_path)
    unless server_script_path.end_with?('.py', '.js', '.rb')
      raise "Server script must be a .py, .js, or .rb file"
    end
    
    command = case File.extname(server_script_path)
              when '.py' then 'python'
              when '.js' then 'node'  
              when '.rb' then 'ruby'
              end
    
    # Connect to MCP server via stdio
    @session = MCP::Client.new(
      transport: :stdio,
      command: command,
      args: [server_script_path]
    )
    
    @session.connect
    
    # List available tools
    tools_response = @session.list_tools
    @available_tools = tools_response[:tools] || []
    
    puts "\nConnected to server with tools: #{@available_tools.map { |t| t[:name] }}"
  end
  
  def process_query(query)
    messages = [
      {
        role: 'user',
        content: query
      }
    ]
    
    # Convert MCP tools to Anthropic format
    anthropic_tools = @available_tools.map do |tool|
      {
        name: tool[:name],
        description: tool[:description],
        input_schema: tool[:inputSchema] || tool[:input_schema]
      }
    end
    
    # Make initial request to Anthropic
    response = call_anthropic(messages, anthropic_tools)
    final_text = []
    
    response['content'].each do |content|
      case content['type']
      when 'text'
        final_text << content['text']
      when 'tool_use'
        tool_name = content['name']
        tool_args = content['input']
        
        # Execute tool call via MCP session
        result = @session.call_tool(tool_name, tool_args)
        final_text << "[Calling tool #{tool_name} with args #{tool_args}]"
        
        # Continue conversation with tool results
        if content['text'] && !content['text'].empty?
          messages << {
            role: 'assistant',
            content: content['text']
          }
        end
        
        messages << {
          role: 'user',
          content: result[:content] || result['content'] || 'Tool executed successfully'
        }
        
        # Get next response from Anthropic
        follow_up_response = call_anthropic(messages)
        final_text << follow_up_response['content'][0]['text']
      end
    end
    
    final_text.join("\n")
  end
  
  def chat_loop
    puts "\nMCP Client Started!"
    puts "Type your queries or 'quit' to exit."
    
    loop do
      print "\nQuery: "
      query = gets.chomp.strip
      
      break if query.downcase == 'quit'
      
      begin
        response = process_query(query)
        puts "\n#{response}"
      rescue StandardError => e
        puts "\nError: #{e.message}"
      end
    end
  end
  
  def cleanup
    @session&.disconnect
  end
  
  private
  
  def call_anthropic(messages, tools = nil)
    uri = URI('https://api.anthropic.com/v1/messages')
    http = Net::HTTP.new(uri.host, uri.port)
    http.use_ssl = true
    
    request = Net::HTTP::Post.new(uri)
    request['Content-Type'] = 'application/json'
    request['x-api-key'] = @anthropic_api_key
    request['anthropic-version'] = '2023-06-01'
    
    body = {
      model: 'claude-sonnet-4-0',
      max_tokens: 1000,
      messages: messages
    }
    
    body[:tools] = tools if tools && !tools.empty?
    
    request.body = JSON.generate(body)
    
    response = http.request(request)
    
    unless response.is_a?(Net::HTTPSuccess)
      raise "Anthropic API error: #{response.code} #{response.message}"
    end
    
    JSON.parse(response.body)
  end
end

def main
  if ARGV.length < 1
    puts "Usage: ruby client.rb <path_to_server_script>"
    exit 1
  end
  
  client = MCPClient.new
  
  begin
    client.connect_to_server(ARGV[0])
    client.chat_loop
  ensure
    client.cleanup
  end
end

if __FILE__ == $0
  main
end