# MemeTrader

MemeTrader is an autonomous 'Meme Coin Trading Company' architecture simulating trading via real-time market data.

This architecture integrates a standalone NOFX trading Go backend, a React Vite frontend, a centralized Hermes Python Agent Gateway for messaging integrations, and a Hermes FastAPI server providing internal APIs (like paper trading) for the agent logic.

---

## 🏛️ Architecture & Services

The system is split into four primary services that run locally, communicating via REST and WebSocket.

```text
┌─────────────────────┐       ┌──────────────────────┐
│                     │       │                      │
│   Hermes Gateway    │       │     NOFX React UI    │
│  (Python, Port 8642)│       │  (Vite, Port 3000)   │
│                     │       │                      │
└─────────┬───────────┘       └─────────┬────────────┘
          │                             │
          ▼                             ▼
┌─────────────────────┐       ┌──────────────────────┐
│                     │       │                      │
│   Hermes FastAPI    │       │   NOFX Go Backend    │
│  (Python, Port 8643)│◄──────┤    (Go, Port 8080)   │
│                     │       │                      │
└─────────────────────┘       └──────────────────────┘
```

### Verified Port Mapping

| Service | Port | Description |
|---------|------|-------------|
| **NOFX React UI** | `3000` | The primary frontend for the application, served using Vite. |
| **NOFX Go Backend** | `8080` | The core trading backend, handling exchanges, JWT auth, and live orders. |
| **Hermes FastAPI** | `8643` | The internal API handling AI tools and paper-trading integrations for the agent. |
| **Hermes Gateway** | `8642` | The messaging integration bridge for Telegram, Discord, etc. |

---

## 🚀 Quick Setup & Installation

Before starting, ensure you have Python 3.11+, Go 1.21+, Node.js (v22+), and `openssl` installed.

### 1. Setup Environment
Copy the example environment configuration:
```bash
cp .env.example .env
```
*(Ensure `RSA_PRIVATE_KEY` and other credentials are appropriately populated, though `start-nofx.sh` currently attempts to ephemerally generate them).*

### 2. Install Dependencies

**Python Dependencies:**
```bash
uv venv
source .venv/bin/activate
uv pip install -e ".[all,dev]"
```

**NOFX Go Backend:**
```bash
cd nofx
go mod download
```

**NOFX React UI:**
```bash
cd nofx-ui
npm install
```

### 3. Start the System

MemeTrader is completely containerized through a bash script orchestrator. To launch all four services simultaneously:

```bash
./start-memetrader.sh
```

You can view backend logs dynamically:
- NOFX Backend: `tail -f /tmp/nofx.log` or `/tmp/nofx-backend.log`
- UI: `tail -f /tmp/nofx-ui.log`
- Hermes FastAPI: `tail -f /tmp/hermes-fastapi.log`

---

## ⚠️ Known Issues & Current State

This project is actively undergoing auditing and repairs.
See `TASKS.md` for a complete breakdown of existing issues. Some notable items include:

- **Security Note:** The Hermes FastAPI is unauthenticated if `HERMES_API_KEY` is not present in your `.env`.
- **Trading Tools:** The integration layer between the Hermes Agent (`tools/nofx_trading_tool.py`) and the NOFX Go Backend is currently severely degraded and misroutes to non-existent endpoints (e.g. `/api/portfolio`).
- **Secret Generation:** The NOFX Backend generates ephemeral private keys in the startup script, invalidating tokens across restarts.

---

## 📚 Community & Contributing
- 🐛 Issues: Check `TASKS.md` for our primary bug tracking.

*Built from the Hermes Agent Architecture for MemeTrader.*
