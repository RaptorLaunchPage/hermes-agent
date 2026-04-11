# MemeTrader Gap Analysis & Backlog

## ❌ Broken Functionality
1. **WebSocket Market Monitor Integration (Dead Code Path)**
   - **File:** `nofx/main.go`
   - **Reference:** `go market.NewWSMonitor(150).Start(nil)`
   - **Problem:** The WebSocket market monitor initialization is fully commented out in `main.go`. The comment explicitly states: "WebSocket market monitor is NO LONGER USED. All K-line data now comes from CoinAnk API instead of Binance WebSocket cache."
   - **Impact:** Medium. Any components depending on the local WS cache are broken or bypassing the cache entirely and creating heavy HTTP overhead to CoinAnk.
   - **Fix:** Properly remove the dead code and the related `nofx/market/data.go` websocket structs if no longer in use, or re-architect to use a CoinAnk WS feed if one exists to reduce API polling overhead.

2. **Cron Scheduler Process Management**
   - **File:** `gateway/fastapi_server.py`
   - **Reference:** Endpoints under `/api/jobs/*` (e.g. `trigger_job`, `pause_job`).
   - **Problem:** FastAPI calls methods in `cron/jobs.py` which mutate a JSON file state. If `cron/scheduler.py` is not running continuously in the background, jobs never execute. There is no supervisor ensuring the scheduler daemon remains alive across crashes.
   - **Impact:** High. User-scheduled tasks will silently fail to execute if the standalone cron daemon exits.
   - **Fix:** Integrate the cron scheduler as a native `asyncio.Task` background runner inside the FastAPI app lifecycle `lifespan(app: FastAPI)` so it runs implicitly when port 8643 is up.

## ⚠️ Partially Implemented Features
1. **NOFX Trading Tooling in Agent Context**
   - **File:** `tools/nofx_trading_tool.py`
   - **Reference:** The `_api_request` function wrapper.
   - **Problem:** While basic wrapper functions exist, error handling is rudimentary (just `response.raise_for_status()`). It lacks structured parsing for JSON decode errors or API downtime, leading to raw Python exceptions bubbling up to the Agent Loop which confusingly terminates the AI session.
   - **Impact:** Medium. Unhandled API failures cause broken AI trajectories.
   - **Fix:** Wrap NOFX API calls in `try/except` blocks returning structured error dictionaries (e.g., `{"error": "NOFX API unreachable"}`) so the AI can gracefully handle and retry or inform the user.

2. **Telegram Bot Hot Reloading**
   - **File:** `nofx/main.go` and `nofx/api/server.go`
   - **Reference:** `telegramReloadCh := make(chan struct{}, 1)`
   - **Problem:** The system supports a reload channel for updating the Telegram bot token via API, but the `telegram` bot loop might not safely release OS resources/connections when restarted midway.
   - **Impact:** Low/Medium. Could lead to goroutine leaks or duplicate message handling on frequent token rotations.
   - **Fix:** Ensure context cancellation propagates fully through the `telegram.Start` implementation before launching the new routine.

## 🧪 Stubbed / Placeholder Code
1. **Paper Trading "Mock" Wallets**
   - **File:** `tools/trading/paper_engine.py`
   - **Reference:** `address=f"0x{''.join([format(i, '02x') for i in range(20)])}"`
   - **Problem:** The paper engine generates completely random fake addresses and private keys. Transactions are fully mocked in memory `current_balance[token] -= amount` rather than actually simulating the chain data or realistic slippage.
   - **Impact:** Low. It works for UI demos but fails for backtesting complex DeFi logic.
   - **Fix:** Clearly document this as a simplified ledger and not a true EVM simulator. Add basic mock slippage calculation.

## 🔥 Critical Bugs / Risks
1. **Global Paper Engine State Mutation**
   - **File:** `tools/trading/paper_engine.py`
   - **Reference:** `global _paper_engine` and `get_paper_engine()`
   - **Problem:** The paper trading engine state is stored in a single global variable instantiated in the FastAPI server. If the server scales to multiple workers (`uvicorn --workers 4`), the paper trading state will be fractured across processes, leading to inconsistent balances and race conditions.
   - **Impact:** High. Unreliable paper trading API responses.
   - **Fix:** Migrate the Paper Trading ledger state into the SQLite database (`hermes_state.py` or a new DB file) instead of relying on an in-memory python dictionary.

2. **Cleartext Password Handling in Auth**
   - **File:** `nofx/api/server.go`
   - **Reference:** Configuration loading `st, err := store.NewWithConfig(store.DBConfig{ Password: cfg.DBPassword })`
   - **Problem:** The DB password is read from `.env` and handled in raw memory. Similarly, API keys (Binance, Bybit) are stored in the database.
   - **Impact:** High. Risk of credential exposure.
   - **Fix:** Ensure `cryptoService` is universally applied to ALL sensitive database columns, not just a subset, and ensure proper sanitization in loggers.

## 🧹 Tech Debt / Cleanup Needed
1. **Dual Configuration Loading**
   - **File:** `start-memetrader.sh` and `start-nofx.sh`
   - **Problem:** There are multiple bash scripts generating overlapping environment variables (e.g. `RSA_PRIVATE_KEY` generated dynamically in one script but read from `.env` elsewhere).
   - **Impact:** Low but confusing for developers.
   - **Fix:** Unify all configuration bootstrapping into a single `.env` template flow initialized by `hermes setup`.

2. **Redundant API Declarations**
   - **File:** `nofx/api/route_registry.go`
   - **Reference:** `routeWithSchema` string blobs.
   - **Problem:** Route schemas are defined as massive, raw string blobs passed directly into documentation structures rather than leveraging standard OpenAPI/Swagger generation (like `swaggo/swag`).
   - **Impact:** High tech debt. Schema documentation will easily fall out of sync with actual request structs.
   - **Fix:** Implement automated OpenAPI doc generation using struct tags.

## 🚀 Missing Features (Implied but not implemented)
1. **Real Model Context Compression in NOFX**
   - **File:** `nofx/kernel/engine.go`
   - **Problem:** While Hermes implements `context_compressor.py`, the NOFX Go backend creates a direct connection to AI providers (e.g. via MCP/providers) for trade execution logic but lacks token compression for long-running trader loops. Over time, prompt context will bloat and hit API limits.
   - **Impact:** Medium. Long-running AI agents will eventually crash or become overly expensive due to token limits.
   - **Fix:** Port or integrate Hermes's token-budgeting and context summarization logic into the `kernel.AutoTraderLoop`.
