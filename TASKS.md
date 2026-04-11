# TASKS.md

## Broken Functionality
*   **File:** `nofx/web/`
*   **Issue:** The local WebSocket cache for market data is deprecated/dead code. The backend now uses the CoinAnk API.
*   **Severity:** Medium (Code cleanup needed).
*   **Fix:** Remove the dead WebSocket caching code in `nofx/web/` and ensure all market data retrieval cleanly relies on the CoinAnk API implementation.

## Partially Implemented Features
*   **File:** Vercel deployment scripts (Not explicitly named, handled in manual process documented in old TASKS.md)
*   **Issue:** Deployment of the NOFX UI to Vercel is a manual process and not fully integrated into the CI/CD or agent capabilities.
*   **Severity:** Low
*   **Fix:** Create a GitHub Action or an automated script that utilizes the Vercel CLI to deploy the `nofx-ui/` directory automatically upon updates to the `main` branch.

## Tech Debt
*   **File:** `tools/nofx_trading_tool.py`
*   **Issue:** Relies on HTTP calls to the NOFX backend without apparent robust retry mechanisms for network failures between the agent and the trading engine.
*   **Severity:** Medium
*   **Fix:** Implement exponential backoff or use a robust request library configuration to handle transient network issues when communicating with the `localhost:8080` API.

## Missing Implied Features
*   **File:** `hermes_state.py`
*   **Issue:** While WAL mode is mentioned, the integration between the NOFX backend state and Hermes agent state isn't unified, leading to potential discrepancies between what the agent "remembers" and the actual portfolio state if trades are executed via the UI.
*   **Severity:** High
*   **Fix:** Implement a state sync mechanism or webhook listener in Hermes to update its internal memory when external changes occur in the NOFX backend.
