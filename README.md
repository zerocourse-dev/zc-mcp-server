# MCP-Powered Development Tool

A ZeroCourse project for Course 12.5: The Modern Software Developer (Week 13).

## What You'll Build

A Model Context Protocol (MCP) server in Ruby that exposes development tools for AI coding assistants. MCP is the open protocol that lets AI models connect to tools and data sources — understanding it is essential for modern AI-assisted development.

| Class | Description |
|-------|-------------|
| `Tool` | Represents a tool with name, description, and JSON schema |
| `ToolRegistry` | Stores and looks up registered tools |
| `JsonRpcHandler` | Handles JSON-RPC 2.0 requests and dispatches to tools |
| `SchemaInspector` | Inspects model schemas (columns, associations) |
| `McpServer` | Top-level server wiring registry and handler |

## Getting Started

1. Install dependencies: `bundle install`
2. Run the tests: `bundle exec rspec` (all fail initially)
3. Open `lib/mcp_server.rb` and implement each class
4. Run tests again to check progress

## Tips

- Start with `Tool` — it's the simplest class with no dependencies
- Then `ToolRegistry` — it just stores and retrieves Tools
- `JsonRpcHandler` is the core — it parses JSON-RPC requests and routes them
- `SchemaInspector` is a concrete tool implementation
- `McpServer` ties everything together — implement it last
- JSON-RPC 2.0 spec: requests have `jsonrpc`, `method`, `params`, `id`; responses have `jsonrpc`, `result` or `error`, `id`

## Running Tests

```
bundle exec rspec                        # Run all tests
bundle exec rspec --format doc           # Verbose output
bundle exec rspec spec/ -e "Tool"        # Run only Tool tests
```
