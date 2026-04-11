# TASKS.md - Comprehensive Codebase Audit & Gap Analysis

## ❌ Broken Functionality & Critical Bugs

**Issue 1**
- **File path:** `nofx/api/crypto_handler.go`
- **Exact code reference:** Line 91 (`// TODO: Add validation for other chains`)
- **Problem description:** Missing chain validation for non-default crypto chains when routing crypto transactions.
- **Impact:** High (Risk of cross-chain routing failures).
- **Suggested fix:** Implement validation checks for Ethereum, Solana, and Base chain parameters before passing to the exchange API.

**Issue 2**
- **File path:** `nofx/trader/lighter/orders.go`
- **Exact code reference:** Line 190 (`// TODO: Check order type, only cancel stop orders`)
- **Problem description:** Stop order cancellation logic lacks a check to filter out non-stop orders.
- **Impact:** Medium (Unintended cancellation of limit/market orders).
- **Suggested fix:** Add an `if order.Type == StopOrder` check before issuing the cancel command.

**Issue 3**
- **File path:** `run_agent.py`
- **Exact code reference:** Line 5402 (`# TODO: Nous Portal will add transparent proxy support — re-enable`)
- **Problem description:** Transparent proxy support for the Nous Portal is explicitly disabled/commented out.
- **Impact:** High (Connectivity issues for portal users).
- **Suggested fix:** Re-enable and configure the proxy logic once the Portal API supports it.

**Issue 4**
- **File path:** `gateway/fastapi_server.py`
- **Exact code reference:** App initialization and routing (Monolithic)
- **Problem description:** The file mixes UI logic, trading endpoints, and job endpoints making it monolithic and difficult to test.
- **Impact:** Medium (High technical debt).
- **Suggested fix:** Break the application into API routers (e.g., `router_jobs.py`, `router_trading.py`).

## ⚠️ Partially Implemented Features

**Issue 5**
- **File path:** `tools/nofx_trading_tool.py`
- **Exact code reference:** `nofx_portfolio` and `nofx_strategies` methods
- **Problem description:** Tools exist to query the Go backend, but the backend endpoints are undocumented and lack tests.
- **Impact:** Medium (Agent may fail to retrieve portfolio data reliably).
- **Suggested fix:** Write tests for the corresponding Go handlers and document the expected JSON schema.

**Issue 6**
- **File path:** `tools/crypto/price_oracle.py`
- **Exact code reference:** `get_token_price`
- **Problem description:** Handles CoinGecko pricing but lacks fallback mechanisms if CoinGecko rate-limits or goes down.
- **Impact:** High (Trading logic fails if prices are unavailable).
- **Suggested fix:** Add a secondary oracle fallback (e.g., Binance public API or DexScreener).

**Issue 7**
- **File path:** `nofx/trader/auto_trader_grid.go`
- **Exact code reference:** Regime detection loop
- **Problem description:** Grid auto-trader has basic regime detection but needs refinement on complex market shifts (e.g., sudden high volatility).
- **Impact:** Medium (Suboptimal trading in volatile markets).
- **Suggested fix:** Integrate a robust ATR (Average True Range) calculator to adjust grid spacing dynamically.

## 🧪 Stubbed / Placeholder Code

**Issue 8**
- **File path:** `environments/hermes_base_env.py`
- **Exact code reference:** Lines 537, 659, 669, 682, 704, 714
- **Problem description:** Multiple methods raise `NotImplementedError`, indicating the base environment class is incomplete.
- **Impact:** Low (Test/Mock environment limitations).
- **Suggested fix:** Implement the required stubs or convert the class into an explicit abstract base class (ABC) where appropriate.

**Issue 9**
- **File path:** `agent/memory_provider.py`
- **Exact code reference:** Line 137
- **Problem description:** Base provider raises `NotImplementedError` for unhandled tools.
- **Impact:** Low.
- **Suggested fix:** Return a graceful failure message instead of a raw exception to the agent loop.

**Issue 10**
- **File path:** Multiple Go Test Files (`kline_ws_test.go`, `base_coin_test.go`, `kline_test.go`)
- **Exact code reference:** Usage of `context.TODO()`
- **Problem description:** The tests use `context.TODO()` instead of properly initialized `context.Background()` or timeout contexts.
- **Impact:** Low.
- **Suggested fix:** Replace `context.TODO()` with `context.Background()`.

**Issue 11**
- **File path:** `nofx/trader/lighter/account.go`
- **Exact code reference:** Line 354 (`// TODO: Get symbol precision from API`)
- **Problem description:** Symbol precision is hardcoded rather than fetched dynamically from the Lighter exchange API.
- **Impact:** Medium (Order rejection due to precision errors).
- **Suggested fix:** Cache the precision metadata from the exchange during startup and reference it here.

## 🧹 Tech Debt / Cleanup Needed

**Issue 12**
- **File path:** `tools/file_operations.py`
- **Exact code reference:** Line 25
- **Problem description:** Test code hardcodes a search string `"TODO"` which creates noise in codebase audits.
- **Impact:** Low.
- **Suggested fix:** Change the test search string to a unique mock value (e.g., `"MOCK_SEARCH_TERM"`).

**Issue 13**
- **File path:** `nofx/api/handler_*.go`
- **Exact code reference:** Entire files
- **Problem description:** Handlers contain massive amounts of business logic that should be abstracted to a service layer.
- **Impact:** Medium.
- **Suggested fix:** Refactor into a Controller -> Service -> Repository pattern.
