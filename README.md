# MemeTrader

MemeTrader is an autonomous Meme Coin Trading Company that simulates trading using real-time market and social data. It is built on top of the Hermes Agent framework and the NOFX trading engine.

## Architecture

MemeTrader consists of several interconnected components:

*   **Hermes Agent Stack:**
    *   **Hermes Gateway (Port 8642):** Handles connections to messaging platforms like Telegram and Discord.
    *   **Hermes FastAPI (Port 8643):** The control plane for the agent, handling sessions, memory, jobs, and tools.
*   **NOFX Trading Engine:**
    *   **NOFX Go Backend (Port 8080):** The core trading engine connecting to various exchanges. It uses the CoinAnk API for market data.
    *   **NOFX React UI (Port 3000):** The web-based frontend for monitoring and managing trades.

```mermaid
graph TD
    User((User)) -->|CLI/Chat| HermesGateway[Hermes Gateway\nPort: 8642]
    User -->|Web UI| NOFXReact[NOFX React UI\nPort: 3000]

    HermesGateway --> HermesFastAPI[Hermes FastAPI\nPort: 8643]
    NOFXReact --> NOFXGo[NOFX Go Backend\nPort: 8080]

    HermesFastAPI -->|Tool Calls| NOFXGo

    NOFXGo -->|Market Data| CoinAnk[CoinAnk API]
    NOFXGo -->|Execution| Exchanges[(Exchanges)]
```

## Setup and Installation

1.  **Dependencies:** Ensure Python >= 3.11, Node.js, Go, and Vite are installed.
2.  **Start Services:**
    *   You can start the entire stack using: `./start-memetrader.sh`
    *   Alternatively, start only the NOFX backend using: `./start-nofx.sh`
3.  **Environment Variables:** Configure necessary API keys in your `.env` file (e.g., `nofx_api_token`, `nofx_api_url`, messaging platform tokens).

## Verified Features

*   **Agent Interaction:** Full interactive CLI and messaging gateway support for querying, managing, and automating trading tasks.
*   **Trading Execution:** Integration with the NOFX Go backend allows the Hermes agent to execute trades, view portfolios, and manage strategies (`tools/nofx_trading_tool.py`).
*   **Tool Calling:** Robust tool invocation system via the Model Context Protocol (MCP) and built-in Python tools.
*   **Persistent State:** SQLite-based storage (`hermes_state.py`) with WAL mode and FTS5 full-text search for robust session and memory management.
*   **Scheduled Tasks:** Built-in cron scheduler (`cron/scheduler.py`) for automated operations.

## Directory Structure

*   `agent/`: Core logic for the Hermes agent.
*   `tools/`: Python tools exposed to the agent (e.g., `nofx_trading_tool.py`).
*   `gateway/`: Code for connecting to messaging platforms.
*   `nofx/`: The NOFX Go backend code.
*   `nofx-ui/`: The NOFX React frontend code.
*   `cron/`: Task scheduling system.
*   `skills/`: Dynamically updated procedural memory for the agent.

## Known Issues (from TASKS.md)

*   **Vercel Deployment:** The automated deployment of the NOFX frontend to Vercel is currently incomplete and requires manual steps.
*   **Integration Completion:** Some tasks regarding Hermes and NOFX integration are still pending finalization according to the internal task tracker.

## API Endpoints (NOFX Backend - Partial List)

*   `GET /api/health`: Health check endpoint.
*   `POST /api/register`: User registration.
*   `POST /api/login`: User login (returns JWT).
*   *Other trading-related endpoints are handled via internal tool calls.*
