# MemeTrader

MemeTrader is an autonomous AI agent designed for trading meme coins. It is a fork of the Hermes Agent framework integrated deeply with the NOFX trading engine.

## 1. Project Overview
MemeTrader acts as an AI-driven trading system operating across a Python/FastAPI agent layer (Hermes) and a highly concurrent Go trading backend (NOFX). It features real-time strategy adjustments, a procedural memory skills system, and a React-based Workspace UI.

**Current Status:** The core LLM (Hermes) and NOFX tools are functional. The agent can converse, recall memories, and execute standard trades. However, edge-case logic (especially regarding specific exchange precision handling, stop-loss cancellations on Lighter, and multi-chain validation) remain partially implemented and require attention.

## 2. Real Architecture
### Services Breakdown
1. **Hermes FastAPI (`8643`)**:
   - **Role:** Control plane for the AI agent.
   - **Responsibilities:** Handles chat completions, LLM tool routing, session management (SQLite-backed), job scheduling, skills/memory recall, and acts as the proxy for trading requests.
2. **Hermes Gateway (`8642`)**:
   - **Role:** External messaging gateway.
   - **Responsibilities:** Manages WebSocket and HTTP connections to external platforms like Telegram, Discord, and Slack.
3. **NOFX Go Backend (`8080`)**:
   - **Role:** Low-level trading engine.
   - **Responsibilities:** Manages direct API connections to crypto exchanges (Binance, Bybit, Lighter, Hyperliquid, etc.), runs the auto-trading loops (e.g., Grid trading), calculates portfolio metrics, and handles wallet security/decryption.
4. **NOFX React UI (`3000`)**:
   - **Role:** Web Interface.
   - **Responsibilities:** A Vite/React frontend to monitor workspace chats, view portfolio status, and interact with the Hermes agent.

### Core Data Flow
1. **User Input:** A user sends a message via UI or Telegram.
2. **Hermes Routing:** Gateway/FastAPI receives it, pulls historical memory (via `agent/memory_provider.py`), and prompts the LLM.
3. **Tool Invocation:** The LLM decides to use a trading tool (e.g., `nofx_trade` in `tools/nofx_trading_tool.py`).
4. **NOFX Execution:** The Python tool makes an HTTP request to the NOFX Go backend (`8080`).
5. **Exchange Interaction:** NOFX executes the order on the respective exchange.
6. **Response:** The result propagates back up the chain to the LLM, which formats a human-readable reply.

## 3. Setup (Actual Working Steps)
1. **Prerequisites:** Ensure Go 1.21+ and Python 3.11+ are installed on your system.
2. **Environment:** Copy `.env.example` to `.env` and configure your `OPENROUTER_API_KEY` and `NOFX_API_TOKEN`.
3. **Start All Services:** Run the unified startup script:
   ```bash
   ./start-memetrader.sh
   ```
   *This script cleans up old processes and concurrently starts the FastAPI server, Gateway, NOFX Backend, and Vite UI.*

## 4. Feature Breakdown
### Fully Functional (Verified in Code)
- **Chat & Sessions**: SQLite-backed history tracking across multiple models.
- **Skills & Memory System**: Procedural memory that updates AI behavior based on past interactions (`tools/skills_tool.py`, `tools/memory_tool.py`).
- **Basic Trades**: Standard Market/Limit orders via `tools/nofx_trading_tool.py` routing to NOFX endpoints.
- **Jobs Engine**: Built-in cron-like scheduling for automated checks.

### Partially Functional / Unstable (Use with Caution)
- **Grid Auto-Trader**: (`nofx/trader/auto_trader_grid.go`) - Basic implementation exists but lacks complex regime shift adjustments.
- **Stop Orders**: As noted in `TASKS.md`, order cancellation on some exchanges (e.g. Lighter) does not properly filter order types.
- **Multi-Chain Support**: Cross-chain crypto validation only covers the default chain correctly.

## 5. API Documentation
### FastAPI Core (Hermes) - Port 8643
- `GET /health` - Service health check
- `GET/POST /api/sessions` - CRUD for chat sessions
- `POST /v1/chat/completions` - Direct LLM completion endpoint
- `GET/POST /api/trading/*` - Endpoints for Stats, Portfolio, Balance, and Swap
- `GET/POST /api/jobs` - Manage scheduled agent jobs
- `GET/POST /api/skills/*` - Install/uninstall procedural skills
- `GET/POST /api/memory` - Manage long-term agent memory

### NOFX Backend Core (Go) - Port 8080
- `POST /wallet/validate` - Validates wallet signatures
- `GET /crypto/config` - Returns supported chains/tokens
- `POST /crypto/decrypt` - Decrypts sensitive user data
*(Note: Most trading endpoints are internal and routed via Hermes).*

## 6. Directory Structure Explained
- `agent/`: Core Hermes LLM prompting, context caching, trajectory logging, and memory tracking.
- `gateway/`: Python FastAPI app, websocket server, and multi-channel messaging platform delivery.
- `nofx/`: Go backend source code. Contains subdirectories for API handlers (`nofx/api`), exchange providers (`nofx/provider`), and the trader engine (`nofx/trader`).
- `nofx-ui/`: React + Vite frontend source code for workspace and trading dashboards.
- `tools/`: Python tools exposed to the LLM (e.g., `nofx_trading_tool.py`, `memory_tool.py`).
- `cron/`: Scheduled task manager for Hermes.

## 7. Known Issues
Refer to `TASKS.md` for a comprehensive list of missing, broken, and stubbed functionality.

## 8. Internal Design
1. **Agent Loop (`agent/`):** Uses an orchestrator pattern. Messages are compiled via `prompt_builder.py`, enriched with context from `memory_provider.py`, and sent to the LLM. The LLM returns tool calls, which are parsed and executed synchronously.
2. **Tool System (`tools/`):** Tools are registered via decorators. `nofx_trading_tool.py` acts as a thin wrapper making `requests.post` to the Go backend.
3. **Trading Flow (`nofx/`):** The Go backend receives standardized requests. `api/handler_trader.go` parses the request, then invokes interfaces in `nofx/trader/interface.go` to abstract away specific exchange logic (e.g., Binance vs. Hyperliquid). Wallets are decrypted on the fly using the Go `crypto` package.
