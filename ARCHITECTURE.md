# Architecture Deep Dive

## System Component Diagram
```text
+-----------------------+      +-----------------------+
|  User (Telegram/Web)  | ---> |   NOFX React UI       |
+-----------------------+      +-----------------------+
           |                               |
           v                               v
+-----------------------+      +-----------------------+
| Hermes Gateway (8642) |      | Hermes FastAPI (8643) |
| (Platform Handlers)   |      | (Control Plane)       |
+-----------------------+      +-----------------------+
           |                               |
           +-------------------------------+
                           |
                           v
               +-----------------------+
               |     AI Agent Loop     |
               | (Prompting, Memory,   |
               |  Tool Resolution)     |
               +-----------------------+
                           |
                           v
               +-----------------------+
               |  Python Tools Layer   |
               | (tools/nofx_trading.py|
               +-----------------------+
                           | HTTP Requests (Port 8080)
                           v
               +-----------------------+
               | NOFX Go Backend (8080)|
               | (Auto-Trader Loops,   |
               |  Wallet Security,     |
               |  Order Normalization) |
               +-----------------------+
                           |
                           v
               +-----------------------+
               |   Crypto Exchanges    |
               | (Binance, Bybit,      |
               |  Hyperliquid, Lighter)|
               +-----------------------+
```

## Internal Design & Data Flow
1. **Agent Loop (`agent/`):**
   - Uses an orchestrator pattern. Messages are compiled via `prompt_builder.py`, enriched with context from `memory_provider.py`, and sent to the LLM.
   - The LLM returns tool calls, which are parsed and executed synchronously.
2. **Tool System (`tools/`):**
   - Tools are registered via decorators. `nofx_trading_tool.py` acts as a thin wrapper making `requests.post` to the Go backend.
3. **Trading Flow (`nofx/`):**
   - The Go backend receives standardized requests. `api/handler_trader.go` parses the request.
   - It invokes interfaces in `nofx/trader/interface.go` to abstract away specific exchange logic (e.g., Binance vs. Hyperliquid).
   - Wallets are decrypted on the fly using the Go `crypto` package.
