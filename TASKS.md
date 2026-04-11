# MemeTrader Implementation Tasks

## Priority: HIGHEST
## Last Updated: 2026-04-11

---

## Overall Progress

| Phase | Completed | In Progress | Pending |
|-------|-----------|-------------|----------|
| Phase 1: NOFX Backend | 3/4 | 1/4 | 0/4 |
| Phase 2: Hermes+NOFX Integration | 1/5 | 2/5 | 2/5 |
| Phase 3: UI & Deployment | 2/4 | 1/4 | 1/4 |
| Phase 4: Cleanup & Security | 1/4 | 0/4 | 3/4 |

---

## ❌ Broken Functionality

### Task: Fix NOFX Trading Tools Integration
- **File**: `tools/nofx_trading_tool.py`
- **Problem**:
  - `nofx_portfolio` attempts to call `/api/portfolio` which returns 404 (does not exist on backend).
  - `nofx_positions` lacks the required `trader_id` query parameter for `/api/positions` which causes a 400 Bad Request.
  - `nofx_account` lacks the required `trader_id` query parameter for `/api/account`.
- **Severity**: Critical Bug 🔥
- **Impact**: The Agent completely fails to interact with the NOFX Backend.
- **Suggested Fix**: Update `tools/nofx_trading_tool.py` to route correctly to real endpoints and inject `trader_id` correctly.

---

## ⚠️ Partial Implementations

### Task: Fix NOFX API Environment Variables on Startup
- **File**: `start-nofx.sh` and `nofx/main.go`
- **Problem**: `start-nofx.sh` currently uses hardcoded `JWT_SECRET` and generates `DATA_ENCRYPTION_KEY`/`RSA_PRIVATE_KEY` ephemerally on every start.
- **Severity**: Technical Debt 🧹
- **Impact**: Tokens are invalidated across restarts; secrets are exposed in bash logs.
- **Suggested Fix**: Move secret generation and loading strictly to the `.env` file and validate existence in `main.go`.

---

## 🔐 Security Risks

### Task: Fix FastAPI Unauthenticated Fallback
- **File**: `gateway/fastapi_server.py`
- **Problem**: `verify_api_key()` returns `True` automatically if `HERMES_API_KEY` is not set in the environment, bypassing all API authentication.
- **Severity**: Security Risk 🔐
- **Impact**: The Hermes internal API is fully unauthenticated by default.
- **Suggested Fix**: Change the logic to reject requests (return `False`) if `HERMES_API_KEY` is unset.

### Task: Restrict CORS Wildcards
- **File**: `nofx/api/server.go` and `gateway/fastapi_server.py`
- **Problem**: Both APIs configure CORS as `Allow-Origin: *`.
- **Severity**: Security Risk 🔐
- **Impact**: Any external site can make authenticated/unauthenticated cross-origin requests to these services.
- **Suggested Fix**: Restrict CORS origins via config loading rather than wildcard.

---

## 🧹 Technical Debt / Dead Code

### Task: Remove Duplicate NOFX Web Source Code
- **File**: `nofx/web/`
- **Problem**: The `nofx/web/` directory is completely dead code. The correct React UI was duplicated into `nofx-ui/` which is the one being actively served.
- **Severity**: Technical Debt 🧹
- **Impact**: Confusion for future developers.
- **Suggested Fix**: `rm -rf nofx/web/`

---

## 🚀 Missing but Implied Features

### Task: Implement Vercel Production Environment Parsing
- **File**: `nofx-ui/.env.production`
- **Problem**: `VITE_API_URL` uses a placeholder (`https://your-nofx-backend-url.vercel.app`) but no staging or production deployment script enforces this substitution.
- **Severity**: Missing Feature 🚀
- **Impact**: The UI will break in a production build without manual Vercel configuration.
- **Suggested Fix**: Implement a proper deployment script or dynamic configuration injection.
