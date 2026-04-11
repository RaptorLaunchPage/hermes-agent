# MemeTrader Architecture

MemeTrader is a distributed, multi-component autonomous trading agent system designed around three core pillars:
1. **NOFX React UI:** Web-based frontend providing a control panel and configuration dashboard for human operators.
2. **NOFX Go Backend:** A high-performance trading engine written in Go, directly integrating with crypto exchanges and handling execution.
3. **Hermes Python Stack:** An intelligent orchestration layer for multi-agent capabilities, memory retention, messaging gateway integration, and tool dispatching.

## High-Level Diagram

```mermaid
graph TD
    User([User]) -->|HTTP| ReactUI[NOFX React UI\nPort 3000]
    User -->|Telegram / Discord| Gateway[Hermes Gateway\nPort 8642]

    ReactUI -->|REST APIs| NOFX_Backend[NOFX Trading Engine\nGo, Port 8080]
    ReactUI -->|REST APIs| Hermes[Hermes FastAPI\nPython, Port 8643]
    Gateway -->|Local Comm| Hermes

    NOFX_Backend -->|REST / WS| Exchanges[(Crypto Exchanges\nBinance, Bybit, HyperLiquid, etc.)]
    NOFX_Backend -->|API| MarketData[(Market Data\nCoinAnk, NofxOS)]
    NOFX_Backend -->|API| DB[(SQLite / Postgres)]

    Hermes -->|HTTP| LLMProviders[(LLM Providers\nOpenAI, Anthropic)]
    Hermes -->|API| Tools[(Hermes Tools\nTerminal, Web, Memory, Cron)]
    Hermes -->|Local| StateStore[(Hermes State DB\nSQLite)]
```

## Data and Control Flow

### 1. User Interaction Flow
Users interact with the system via two primary vectors:
* **The React UI:** Handles configurations, creating/managing trading agents, viewing PnL, open positions, and account state.
* **The Messaging Gateway:** Interfaces with Telegram, Discord, etc. It dispatches messages to the Hermes core to converse with the agent.

### 2. Strategy & Trading Execution Flow
* **Configuration:** AI traders are instantiated via the UI and saved to the `NOFX Go Backend` database. Configurations include AI Model selection, platform, risk control settings, and base prompts.
* **Strategy Engine (`kernel` package in NOFX):**
  1. The `AutoTraderLoop` polls data based on interval.
  2. The Strategy Engine grabs market data via CoinAnk or NofxOS API.
  3. Prepares context via prompt building (`prompt_builder.go`).
  4. NOFX communicates over HTTP back to the AI layer (usually via configured MCP providers or the AI model API wrappers in NOFX) to request decisions.
  5. The AI returns a JSON decision (`action: buy/sell/hold`, `leverage`, `amount`).
  6. The `AutoTrader` validates risk controls.
  7. The engine executes the trade against the live exchange via platform-specific SDK integrations (`trader` package in NOFX).

### 3. Agent Tool Dispatch Flow (Hermes)
* The user asks a complex question in Telegram.
* The message hits `gateway/fastapi_server.py`.
* It routes into the `agent_loop.py` (Hermes core).
* Hermes queries `hermes_state.py` for past memory contexts.
* The system constructs a prompt and calls the LLM.
* If the LLM invokes a tool (e.g. `nofx_positions` via `tools/nofx_trading_tool.py`), Hermes parses the call, executes an HTTP request to NOFX (Port 8080), processes the payload, and sends the context back to the LLM.

## Component Breakdown

### Hermes FastAPI (`fastapi_server.py`, Port 8643)
* **Purpose:** Serves as the AI brain and UI backend.
* **Key Components:**
  * Endpoint layer for UI proxying.
  * Cron scheduler and job endpoints (`cron/jobs.py`).
  * Paper Engine simulation for testing simulated trades.

### NOFX Trading Engine (`nofx/main.go`, Port 8080)
* **Purpose:** Core execution and risk management layer.
* **Key Components:**
  * `/nofx/kernel`: Houses the `StrategyEngine` handling context compilation and AI interaction.
  * `/nofx/trader`: Platform integrations (e.g., Binance, Bybit, KuCoin, Gate, Hyperliquid).
  * `/nofx/api`: REST server serving trading execution details to the React UI and Hermes.
  * `/nofx/manager`: `TraderManager` orchestrating multiple trader loops running concurrently.

### NOFX UI (`nofx-ui`, Port 3000)
* **Purpose:** The user-facing dashboard.
* **Key Components:**
  * Component-heavy React frontend. Contains views for configurations, charts (`TradingViewChart`), active positions, and risk management input grids.
