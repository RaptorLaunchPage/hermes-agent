# MemeTrader Autonomous Trading Company

MemeTrader is a full-stack, AI-powered multi-agent autonomous trading system. Originally forked from the [Hermes Agent framework](https://github.com/NousResearch/hermes-agent), it has been transformed into a fully operational crypto trading platform where LLMs directly observe market data and execute trades across multiple exchanges based on defined risk profiles.

> **Note:** This README reflects the *actual* implemented state of the codebase, not aspirational features. See `TASKS.md` for a comprehensive list of known issues and technical debt.

## 1. Project Overview

MemeTrader consists of three primary domains:
*   **A React UI (`nofx-ui`)**: For configuration, dashboarding, and manual oversight.
*   **A Go Trading Engine (`nofx`)**: A backend dedicated to communicating with crypto exchanges, fetching market data (via CoinAnk and NofxOS APIs), managing API keys securely, and executing the trades directed by the AI.
*   **The Hermes Agent Layer (`gateway` / `tools` / `agent`)**: A Python-based intelligence layer providing tool execution, message routing (via platforms like Telegram), procedural memory, and task scheduling.

### What works today:
*   **Cross-Exchange Integration:** Integrations with Binance, Bybit, OKX, Gate, KuCoin, Bitget, Hyperliquid, Indodax, Aster, and Lighter.
*   **AI Auto-Trading Loops:** AI models (Qwen, DeepSeek, OpenAI, Anthropic, Gemini) can be scheduled to scan markets, process quantitative data, make trading decisions, and execute trades automatically.
*   **Simulated Paper Trading:** An in-memory paper trading engine (accessible via the FastAPI server) simulating balance changes without interacting with real blockchains.
*   **Messaging Gateway:** You can interact with the Hermes agent via a unified gateway supporting Telegram, Discord, Slack, and other platforms.

### What is aspirational / experimental:
*   Real token context compression in the Go trading loops.
*   Completely unsupervised high-frequency trading (latency is bound by LLM response times).
*   Perfectly synchronized Paper Trading against live chain states (currently fully mocked).

---

## 2. Real Architecture

The system operates across a set of microservices communicating locally via HTTP.

| Service | Technology | Port | Primary Responsibility |
| :--- | :--- | :--- | :--- |
| **NOFX UI** | React / Vite | `3000` | User dashboard for strategy config and PnL monitoring. |
| **NOFX Engine** | Go | `8080` | Exchange integration, risk controls, live market data (CoinAnk/NofxOS), LLM API routing for trades. |
| **Hermes Gateway** | Python | `8642` | Messaging platform routing (Telegram/Discord/Slack to internal engine). |
| **Hermes API** | Python / FastAPI | `8643` | Brain of the UI, Paper Trading engine, Cron job scheduling, Skill and Tool management. |

*For deeper architectural mapping, see `ARCHITECTURE.md`.*

---

## 3. Setup and Installation

*Requirements: Go 1.21+, Python 3.11+, Node.js (for React UI).*

### Starting the Entire Suite
To start all services locally, you can use the unified startup script. This will compile Go code, install Python dependencies if needed, and start all 4 ports listed above.
```bash
./start-memetrader.sh
```

### Starting Services Individually
**Start the NOFX Go Backend:**
```bash
./start-nofx.sh
# Runs on localhost:8080.
# Requires environment variables like DB_TYPE, RSA_PRIVATE_KEY, and DATA_ENCRYPTION_KEY.
```

**Start the Hermes FastAPI Server:**
```bash
uvicorn gateway.fastapi_server:app --host 127.0.0.1 --port 8643
```

**Start the UI:**
```bash
cd nofx-ui
npm install
npm run dev &
# Starts Vite on port 3000
```

---

## 4. Feature Breakdown

### Trading Engine (Go)
*   **Multi-Exchange Support:** Trade against Binance (Futures), Bybit, OKX, Gate, KuCoin, Bitget, Indodax, Aster, Lighter, and Hyperliquid. **[COMPLETE]**
*   **Risk Control Panel:** Hard-coded limits on leverage, max position size, daily drawdowns configured via UI and enforced in Go. **[COMPLETE]**
*   **Quantitative Market Feeds:** Ingests live order book, Open Interest (OI), and Netflow data from CoinAnk and NofxOS to feed the LLM context. **[COMPLETE]**

### Agent Intelligence (Python)
*   **Tool Ecosystem:** Tools ranging from file manipulation (`read_file`, `write_file`), system shell execution, to specific trading capabilities like `nofx_trade`, `nofx_portfolio`, and `nofx_positions`. **[COMPLETE]**
*   **Cron Automations:** Schedule Python-based AI workflows to trigger autonomously. Output is saved to local disk. **[COMPLETE]** (Note: Relies on `cron/scheduler.py` running in background).
*   **Procedural Memory:** The system retains a SQLite-backed context store and actively summarizes old contexts to remain within LLM context windows (`agent/context_compressor.py`). **[COMPLETE]**

---

## 5. Internal Design

### The Trading Flow
1. A **Trader configuration** is loaded into the `TraderManager` (Go).
2. The `AutoTraderLoop` wakes up based on the user-configured scan interval.
3. Market data is compiled from exchanges and data providers.
4. The Go `StrategyEngine` calls the target AI model (OpenAI, Anthropic, Deepseek, etc.) via its provider wrapper.
5. The LLM processes the system prompt, historical context, and new market indicators.
6. The LLM outputs a structured decision (`buy`, `sell`, `hold`).
7. Risk checks are performed, and if passed, the order is forwarded to the corresponding exchange via Go SDKs.

### The Agent Loop (Hermes)
For general chat interactions (Telegram, Terminal):
1. A message arrives at the gateway and is routed to the `AIAgent`.
2. The agent pulls context from `hermes_state.py` (SQLite DB with FTS5).
3. The LLM generates a response. If the response contains tool calls (e.g., "Get my NOFX positions"), execution halts, the Python tool code executes against `localhost:8080`, and the loop resumes with tool results.

---

## 6. Directory Structure Explained

*   `nofx/` - The core Go trading engine. Handles API serving (`api/`), exchange logic (`trader/`), AI model integration for trading logic (`kernel/`), and state persistence (`store/`).
*   `nofx-ui/` - The React frontend source.
*   `gateway/` - The Python messaging gateway and the FastAPI server serving the UI backend and paper trading engine.
*   `agent/` - The Hermes AI loop logic, prompt builders, context compressors, and memory providers.
*   `tools/` - The Python implementations for all AI-callable tools (browser control, code execution, trading triggers).
*   `cron/` - Job scheduling logic for recurring AI agent tasks.

---

## 7. Auto-Derived API Documentation Summary

### NOFX Trading Engine (`:8080`)
*   `GET /api/health` - System health check.
*   `GET /api/my-traders` - List all user-configured AI traders.
*   `GET /api/traders/:id/config` - Get specific trader configuration.
*   `POST /api/traders/:id/start` - Spin up a live trading loop.
*   `POST /api/traders/:id/stop` - Terminate a live trading loop.
*   `GET /api/positions` - View active live positions on the exchange.
*   `GET /api/orders` - View historical order executions.

### Hermes Control Plane (`:8643`)
*   `GET /v1/models` - List enabled models for Hermes.
*   `POST /api/trading/swap` - Execute a mock trade in the Paper Trading engine.
*   `GET /api/trading/balance` - Get mock balance from the Paper Trading engine.
*   `GET /api/jobs` - List background cron tasks.
*   `POST /api/jobs` - Create a new background AI task.

---

## 8. Known Issues
*Please refer to the `TASKS.md` file for a detailed tracking of system gaps and known issues.*
Notable items include:
*   The Paper Engine is globally instanced in Python memory. This will fail under multiprocess web server deployments.
*   WebSocket data caching in Go was abandoned but code paths remain partially present.
*   The standalone Cron daemon must be manually ensured to run alongside the FastAPI server.
