# frozen_string_literal: true

require "json"

# Represents a single MCP tool with name, description, and input schema.
#
# Tools are the building blocks of an MCP server — each tool describes
# a capability that an AI assistant can invoke.
class Tool
  attr_reader :name, :description, :input_schema

  # Creates a new Tool.
  #
  # @param name [String] the tool's unique identifier
  # @param description [String] human-readable description of what the tool does
  # @param input_schema [Hash] JSON Schema hash describing expected parameters
  def initialize(name:, description:, input_schema: {})
    raise NotImplementedError, "Implement initialize"
  end

  # Returns the tool as a hash suitable for JSON-RPC responses.
  #
  # @return [Hash] tool representation with camelCase keys
  #   { name:, description:, inputSchema: }
  def to_h
    raise NotImplementedError, "Implement to_h"
  end

  # Validates input parameters against the tool's input schema.
  #
  # @param params [Hash] the parameters to validate
  # @return [Array<Boolean, Array<String>>] [valid?, error_messages]
  def validate_input(params)
    raise NotImplementedError, "Implement validate_input"
  end
end

# Stores and looks up registered tools by name.
#
# The registry is the central directory of all tools available
# in an MCP server.
class ToolRegistry
  # Creates an empty tool registry.
  def initialize
    raise NotImplementedError, "Implement initialize"
  end

  # Registers a tool in the registry.
  #
  # @param tool [Tool] the tool to register
  # @return [Tool] the registered tool
  def register(tool)
    raise NotImplementedError, "Implement register"
  end

  # Finds a tool by name.
  #
  # @param name [String] the tool name to look up
  # @return [Tool, nil] the tool, or nil if not found
  def get(name)
    raise NotImplementedError, "Implement get"
  end

  # Returns all registered tools as an array of hashes.
  #
  # @return [Array<Hash>] each tool's to_h representation
  def list
    raise NotImplementedError, "Implement list"
  end

  # Returns a sorted array of all registered tool names.
  #
  # @return [Array<String>] sorted tool names
  def names
    raise NotImplementedError, "Implement names"
  end
end

# Handles JSON-RPC 2.0 request/response for the MCP protocol.
#
# Parses incoming JSON-RPC requests, dispatches them to the appropriate
# handler method, and returns JSON-RPC response strings.
#
# Supported methods:
# - "initialize" — returns server info and capabilities
# - "tools/list" — returns all registered tools
# - "tools/call" — executes a named tool
class JsonRpcHandler
  PROTOCOL_VERSION = "2024-11-05"
  SERVER_NAME = "mcp-server"
  SERVER_VERSION = "1.0"

  PARSE_ERROR = -32_700
  INVALID_REQUEST = -32_600
  METHOD_NOT_FOUND = -32_601
  INVALID_PARAMS = -32_602

  # Creates a new handler backed by the given tool registry.
  #
  # @param registry [ToolRegistry] the registry of available tools
  def initialize(registry)
    raise NotImplementedError, "Implement initialize"
  end

  # Parses a JSON-RPC request and returns a JSON-RPC response.
  #
  # @param json_string [String] a JSON-RPC 2.0 request
  # @return [String] a JSON-RPC 2.0 response
  def handle_request(json_string)
    raise NotImplementedError, "Implement handle_request"
  end
end

# Inspects model schemas — a concrete tool implementation.
#
# Given a hash of model data (columns and associations), provides
# methods to inspect, list, and search model schemas.
class SchemaInspector
  # Creates a new SchemaInspector with model data.
  #
  # @param models_data [Hash] model_name => { columns: [...], associations: [...] }
  def initialize(models_data)
    raise NotImplementedError, "Implement initialize"
  end

  # Returns the schema for a named model.
  #
  # @param name [String] the model name
  # @return [Hash] the model's schema data
  # @raise [ArgumentError] if the model is not found
  def inspect_model(name)
    raise NotImplementedError, "Implement inspect_model"
  end

  # Returns a sorted list of all model names.
  #
  # @return [Array<String>] sorted model names
  def list_models
    raise NotImplementedError, "Implement list_models"
  end

  # Finds models with columns matching the query string.
  #
  # @param query [String] search term (case-insensitive, partial match)
  # @return [Array<Hash>] matching results with model name and column
  def search_columns(query)
    raise NotImplementedError, "Implement search_columns"
  end
end

# Top-level MCP server that wires together registry, handler, and tools.
#
# This is the main entry point — create a server, add tools with
# execute blocks, and call handle() with JSON-RPC requests.
class McpServer
  attr_reader :name, :version

  # Creates a new MCP server.
  #
  # @param name [String] the server name
  # @param version [String] the server version (default "1.0")
  def initialize(name:, version: "1.0")
    raise NotImplementedError, "Implement initialize"
  end

  # Adds a tool to the server with an optional execute block.
  #
  # @param tool [Tool] the tool to register
  # @yield [params] block called when the tool is invoked via tools/call
  # @yieldparam params [Hash] the call parameters
  def add_tool(tool, &execute_block)
    raise NotImplementedError, "Implement add_tool"
  end

  # Handles an incoming JSON-RPC request string.
  #
  # @param json_string [String] a JSON-RPC 2.0 request
  # @return [String] a JSON-RPC 2.0 response
  def handle(json_string)
    raise NotImplementedError, "Implement handle"
  end

  # Returns the number of registered tools.
  #
  # @return [Integer] tool count
  def tool_count
    raise NotImplementedError, "Implement tool_count"
  end
end
