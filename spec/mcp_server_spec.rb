# frozen_string_literal: true

require "spec_helper"
require "json"

RSpec.describe Tool do
  let(:tool) do
    Tool.new(
      name: "schema_inspect",
      description: "Inspect a database model schema",
      input_schema: {
        "type" => "object",
        "properties" => {
          "model" => { "type" => "string" }
        },
        "required" => ["model"]
      }
    )
  end

  it "creates with name, description, and input_schema" do
    expect(tool.name).to eq("schema_inspect")
    expect(tool.description).to eq("Inspect a database model schema")
    expect(tool.input_schema).to include("type" => "object")
  end

  it "to_h returns correct format with camelCase keys" do
    hash = tool.to_h
    expect(hash[:name]).to eq("schema_inspect")
    expect(hash[:description]).to eq("Inspect a database model schema")
    expect(hash[:inputSchema]).to be_a(Hash)
    expect(hash).not_to have_key(:input_schema)
  end

  it "validate_input with valid required fields passes" do
    valid, errors = tool.validate_input({ "model" => "User" })
    expect(valid).to be true
    expect(errors).to be_empty
  end

  it "validate_input with missing required field returns invalid and errors" do
    valid, errors = tool.validate_input({})
    expect(valid).to be false
    expect(errors).to include(a_string_matching(/model/))
  end

  it "validate_input with empty schema always passes" do
    simple_tool = Tool.new(name: "ping", description: "Ping")
    valid, errors = simple_tool.validate_input({ "anything" => "goes" })
    expect(valid).to be true
    expect(errors).to be_empty
  end
end

RSpec.describe ToolRegistry do
  let(:registry) { ToolRegistry.new }
  let(:tool_a) { Tool.new(name: "alpha", description: "Alpha tool") }
  let(:tool_b) { Tool.new(name: "beta", description: "Beta tool") }

  it "registers and retrieves a tool by name" do
    registry.register(tool_a)
    expect(registry.get("alpha")).to eq(tool_a)
  end

  it "returns nil for unknown tool name" do
    expect(registry.get("nonexistent")).to be_nil
  end

  it "list returns all tools as hashes" do
    registry.register(tool_a)
    registry.register(tool_b)
    result = registry.list
    expect(result).to be_an(Array)
    expect(result.length).to eq(2)
    expect(result.first).to be_a(Hash)
    expect(result.map { |t| t[:name] }).to contain_exactly("alpha", "beta")
  end

  it "names returns sorted tool names" do
    registry.register(tool_b)
    registry.register(tool_a)
    expect(registry.names).to eq(["alpha", "beta"])
  end

  it "empty registry: list returns [] and names returns []" do
    expect(registry.list).to eq([])
    expect(registry.names).to eq([])
  end

  it "registering duplicate name overwrites the previous tool" do
    registry.register(tool_a)
    replacement = Tool.new(name: "alpha", description: "Replaced")
    registry.register(replacement)
    expect(registry.get("alpha").description).to eq("Replaced")
    expect(registry.names.length).to eq(1)
  end
end

RSpec.describe JsonRpcHandler do
  let(:registry) { ToolRegistry.new }
  let(:handler) { JsonRpcHandler.new(registry) }

  let(:tool) do
    Tool.new(
      name: "greet",
      description: "Greet someone",
      input_schema: {
        "type" => "object",
        "properties" => { "name" => { "type" => "string" } },
        "required" => ["name"]
      }
    )
  end

  def request(method, params: nil, id: 1)
    payload = { "jsonrpc" => "2.0", "method" => method, "id" => id }
    payload["params"] = params if params
    payload.to_json
  end

  def parse_response(json_string)
    JSON.parse(json_string)
  end

  it "'initialize' returns protocol version and capabilities" do
    response = parse_response(handler.handle_request(request("initialize")))
    result = response["result"]
    expect(result["protocolVersion"]).to eq("2024-11-05")
    expect(result["capabilities"]).to include("tools")
    expect(result["serverInfo"]["name"]).to eq("mcp-server")
  end

  it "'tools/list' returns registered tools" do
    registry.register(tool)
    response = parse_response(handler.handle_request(request("tools/list")))
    tools = response["result"]["tools"]
    expect(tools.length).to eq(1)
    expect(tools.first["name"]).to eq("greet")
  end

  it "'tools/call' executes tool and returns result" do
    registry.register(tool)
    handler.instance_variable_set(:@execute_blocks, { "greet" => ->(params) { "Hello, #{params["name"]}!" } }) if handler.respond_to?(:instance_variable_set)

    # Use McpServer for proper execute block wiring
    server = McpServer.new(name: "test")
    server.add_tool(tool) { |params| "Hello, #{params["name"]}!" }

    response = parse_response(
      server.handle(request("tools/call", params: { "name" => "greet", "arguments" => { "name" => "World" } }))
    )
    expect(response["result"]["content"]).to eq("Hello, World!")
  end

  it "invalid JSON returns error code -32700" do
    response = parse_response(handler.handle_request("not valid json{{{"))
    expect(response["error"]["code"]).to eq(-32_700)
  end

  it "unknown method returns error code -32601" do
    response = parse_response(handler.handle_request(request("unknown/method")))
    expect(response["error"]["code"]).to eq(-32_601)
  end

  it "missing 'method' field returns error code -32600" do
    payload = { "jsonrpc" => "2.0", "id" => 1 }.to_json
    response = parse_response(handler.handle_request(payload))
    expect(response["error"]["code"]).to eq(-32_600)
  end

  it "response includes matching 'id' from request" do
    response = parse_response(handler.handle_request(request("initialize", id: 42)))
    expect(response["id"]).to eq(42)
  end

  it "'tools/call' with unknown tool returns error" do
    response = parse_response(
      handler.handle_request(request("tools/call", params: { "name" => "nonexistent" }))
    )
    expect(response["error"]).not_to be_nil
  end

  it "response is valid JSON string" do
    result = handler.handle_request(request("initialize"))
    expect(result).to be_a(String)
    expect { JSON.parse(result) }.not_to raise_error
  end

  it "handles request with no params gracefully" do
    response = parse_response(handler.handle_request(request("initialize")))
    expect(response["result"]).not_to be_nil
  end
end

RSpec.describe SchemaInspector do
  let(:models_data) do
    {
      "User" => {
        columns: ["id", "email", "name", "created_at"],
        associations: ["has_many :posts", "has_one :profile"]
      },
      "Post" => {
        columns: ["id", "title", "body", "user_id", "created_at"],
        associations: ["belongs_to :user", "has_many :comments"]
      },
      "Comment" => {
        columns: ["id", "body", "post_id", "user_id"],
        associations: ["belongs_to :post", "belongs_to :user"]
      }
    }
  end

  let(:inspector) { SchemaInspector.new(models_data) }

  it "list_models returns sorted model names" do
    expect(inspector.list_models).to eq(["Comment", "Post", "User"])
  end

  it "inspect_model returns column and association data" do
    result = inspector.inspect_model("User")
    expect(result[:columns]).to include("email")
    expect(result[:associations]).to include("has_many :posts")
  end

  it "inspect_model with unknown model raises ArgumentError" do
    expect { inspector.inspect_model("Unknown") }.to raise_error(ArgumentError)
  end

  it "search_columns finds matching models (case insensitive)" do
    results = inspector.search_columns("EMAIL")
    expect(results).not_to be_empty
    expect(results.any? { |r| r[:model] == "User" }).to be true
  end

  it "search_columns with no matches returns empty array" do
    expect(inspector.search_columns("zzz_nonexistent")).to eq([])
  end

  it "search_columns matches partial column names" do
    results = inspector.search_columns("user_")
    models = results.map { |r| r[:model] }.uniq
    expect(models).to include("Post")
    expect(models).to include("Comment")
  end
end

RSpec.describe McpServer do
  let(:server) { McpServer.new(name: "test-server", version: "2.0") }

  it "creates with name and version" do
    expect(server.name).to eq("test-server")
    expect(server.version).to eq("2.0")
  end

  it "add_tool increases tool_count" do
    tool = Tool.new(name: "ping", description: "Ping")
    server.add_tool(tool)
    expect(server.tool_count).to eq(1)
  end

  it "handle delegates to JsonRpcHandler" do
    request = { "jsonrpc" => "2.0", "method" => "initialize", "id" => 1 }.to_json
    response = JSON.parse(server.handle(request))
    expect(response["result"]["protocolVersion"]).to eq("2024-11-05")
  end

  it "full integration: add tools, call initialize, list tools, call tool" do
    tool = Tool.new(name: "add", description: "Add numbers", input_schema: {
      "type" => "object",
      "properties" => { "a" => { "type" => "number" }, "b" => { "type" => "number" } },
      "required" => %w[a b]
    })
    server.add_tool(tool) { |params| params["a"] + params["b"] }

    # Initialize
    init_resp = JSON.parse(server.handle(
      { "jsonrpc" => "2.0", "method" => "initialize", "id" => 1 }.to_json
    ))
    expect(init_resp["result"]["serverInfo"]["name"]).to eq("mcp-server")

    # List tools
    list_resp = JSON.parse(server.handle(
      { "jsonrpc" => "2.0", "method" => "tools/list", "id" => 2 }.to_json
    ))
    expect(list_resp["result"]["tools"].length).to eq(1)

    # Call tool
    call_resp = JSON.parse(server.handle(
      { "jsonrpc" => "2.0", "method" => "tools/call", "id" => 3,
        "params" => { "name" => "add", "arguments" => { "a" => 3, "b" => 4 } } }.to_json
    ))
    expect(call_resp["result"]["content"]).to eq(7)
  end

  it "tool_count starts at 0" do
    expect(server.tool_count).to eq(0)
  end
end
