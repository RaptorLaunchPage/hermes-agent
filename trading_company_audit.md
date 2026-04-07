# Architectural Audit: Autonomous Meme Coin Trading Company on Hermes

This report details how to map the requirements of an autonomous "Meme Coin Trading Company" onto the existing Hermes Agent framework architecture. The goal is to turn a simulated $10 into $100,000 using real-time market and social data, ensuring 24/7 continuous operation, robust data ingestion, a reliable simulation ledger, and a self-improvement mechanism.

---

## 1. The Continuous Loop (The Board of Directors)

**Requirement:** How does Hermes handle long-running, continuous tasks and scheduling? Are there latency guardrails, rate limits, or context-window bottlenecks we need to bypass so the agent can run 24/7 without human intervention?

**Hermes Architecture Analysis:**
Hermes handles continuous and scheduled tasks natively via its **cron module** (`cron/scheduler.py`).

*   **Scheduling and Execution:**
    *   The `cron/scheduler.py` uses a `tick()` function that runs in a background thread of the gateway. It checks for due jobs and executes them via `run_job()`.
    *   Jobs are defined with a schedule (cron expression or interval) and a prompt.
    *   Execution involves spinning up an isolated `AIAgent` instance (`run_agent.py`) for the job's prompt. The agent executes tool loops until completion.

*   **Latency Guardrails & Rate Limits:**
    *   **Inactivity Timeout:** The `AIAgent` runs the cron job with an inactivity-based timeout (`HERMES_CRON_TIMEOUT`, default 600s or 10 mins). If the agent gets stuck (e.g., a hung API call or infinite loop with no activity), the background thread will forcefully interrupt it with a `TimeoutError`.
    *   **Provider Rate Limits:** The `AIAgent` automatically handles HTTP 429 rate limit responses with exponential backoff and retries (up to `_MAX_RECONNECT_RETRIES` times, checking `Retry-After` headers).
    *   **Provider Fallbacks:** Hermes supports a fallback chain (`fallback_model` or `fallback_providers`). If the primary provider is exhausted or down, it automatically routes the turn to the next provider.

*   **Context-Window Bottlenecks:**
    *   **Context Compressor:** Hermes features an automatic `ContextCompressor` (`agent/context_compressor.py`). When the token count approaches the configured threshold (e.g., 50% or 85% of the model's context limit), it compresses the history by summarizing older turns while preserving the system prompt, tool definitions, and recent interactions.
    *   **Session Hygiene:** The gateway has a "Session hygiene" mechanism (`gateway/run.py`) that proactively triggers context compression for excessively large transcripts before sending them to the LLM, preventing fatal `context_length_exceeded` errors.
    *   **Stateless Cron Runs:** By default, cron jobs run with `skip_memory=True` to avoid corrupting the user profile. For a trading loop, if the context grows too large across many ticks, the agent state can be handled statelessly: each tick reads the latest state from the ledger and only needs to consider recent market data, keeping the context window small.

**Blueprint for Trading Company:**
1.  Define a recurring interval job (e.g., every 5 minutes).
2.  The job prompt instructs the agent to:
    *   Ingest market and social data (via MCP/Tools).
    *   Read the current simulation ledger.
    *   Apply trading rules.
    *   Execute simulated trades (via updating the ledger).
3.  Configure `HERMES_CRON_TIMEOUT` appropriately for the expected duration of a single evaluation tick.
4.  Rely on the `ContextCompressor` if the trading analysis requires multi-step reasoning within a single tick, or keep each tick stateless, reading/writing state directly to the ledger.

---

## 2. Data Ingestion (The Analysts)

**Requirement:** How does the tool registration and MCP (Model Context Protocol) system work? Map out exactly where we will plug in high-frequency data streams for both Market Data (e.g., DexScreener/Raydium) and Social Sentiment (e.g., Twitter/Telegram scraping).

**Hermes Architecture Analysis:**
Hermes provides a dual-layer tool ecosystem: **Standard Python Tools** and **MCP (Model Context Protocol) Clients**.

*   **Standard Python Tools (`tools/registry.py` & `model_tools.py`):**
    *   Tools are registered centrally via `registry.register()`, requiring a name, a toolset (e.g., `web`, `file`), a JSON schema, and a handler function.
    *   The central `ToolRegistry` is queried by `get_tool_definitions` to pass schemas to the LLM.
*   **MCP System (`tools/mcp_tool.py` & `mcp_serve.py`):**
    *   Hermes acts as an MCP *Client*. It reads `mcp_servers` configuration from `config.yaml` and connects to external MCP servers via `stdio` (spawning subprocesses like `npx`) or `HTTP` (StreamableHTTP transport).
    *   `tools/mcp_tool.py` automatically discovers tools exposed by connected MCP servers and dynamically registers them into the `ToolRegistry` with the prefix `mcp_<server>_<tool>`.
    *   This is ideal for delegating complex, external-dependency-heavy integrations (like Playwright scrapers) to separate processes in Node.js or other languages without polluting the core Python environment.

**Blueprint for Trading Company:**

*   **Market Data (DexScreener/Raydium):**
    *   **Approach:** Implement as **Standard Python Tools**.
    *   **Location:** Create a new module `tools/trading_tools.py`.
    *   **Tools:** Register tools like `get_token_price(address)`, `get_liquidity_pool(address)`, `get_token_volume_1h(address)`.
    *   **Implementation:** These tools will make simple HTTP requests to the DexScreener API or Solana/Raydium RPC endpoints. They are fast, stateless, and easily handled in Python. Register them under a new toolset: `meme_trading`.

*   **Social Sentiment (Twitter/Telegram scraping):**
    *   **Approach:** Implement via an **External MCP Server**.
    *   **Location:** Create a separate Node.js or Python MCP server (e.g., `sentiment-mcp-server`).
    *   **Integration:** Configure `config.yaml` to include this server:
        ```yaml
        mcp_servers:
          sentiment_scraper:
            command: "npx"
            args: ["-y", "my-twitter-scraper-mcp"]
        ```
    *   **Tools:** The MCP server will expose tools like `get_twitter_sentiment(cashtag)`, `get_telegram_mentions(contract)`. Hermes will automatically register these as `mcp_sentiment_scraper_get_twitter_sentiment`.
    *   **Why MCP?** High-frequency scraping often requires browser automation (Puppeteer/Playwright) or complex session management. Isolating this in an MCP server keeps the Hermes core stable and allows using the best language/libraries for the scraping job.

---

## 3. The Simulation Ledger (The Accounting Dept)

**Requirement:** Perform a deep dive into the memdir and SQLite database. How can we extend this schema to create a secure 'Paper Trading Ledger' that tracks our $10 to $100k win condition and resets upon success or failure?

**Hermes Architecture Analysis:**
Hermes manages state primarily through its SQLite database (`hermes_state.py`) and memory files (`tools/memory_tool.py`).

*   **SQLite Database (`hermes_state.py`):**
    *   The `SessionDB` manages `sessions` and `messages`. It uses Write-Ahead Logging (WAL) for concurrent access.
    *   It is designed to track conversation transcripts and token usage (`input_tokens`, `estimated_cost_usd`, etc.).
*   **Memory Directory (`tools/memory_tool.py`):**
    *   The `MemoryStore` manages `MEMORY.md` and `USER.md` in `~/.hermes/memory/`. It provides tools to append, remove, or replace entries.

**Blueprint for Trading Company:**

*   **Approach: Dedicated SQLite Ledger Table (Recommended)**
    *   While the `memory_tool` could theoretically manage a markdown ledger, it is prone to hallucination for strict numerical accounting and high-frequency updates.
    *   **Extension:** Extend `hermes_state.py` (or create a parallel `trading_state.py` to keep the core clean).
    *   **Schema:** Create a `trading_ledger` table:
        ```sql
        CREATE TABLE IF NOT EXISTS trading_ledger (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            timestamp REAL NOT NULL,
            action TEXT NOT NULL, -- BUY, SELL, RESET
            token_address TEXT,
            amount_usd REAL NOT NULL,
            amount_tokens REAL NOT NULL,
            price_usd REAL NOT NULL,
            balance_usd REAL NOT NULL,
            reason TEXT
        );
        ```
    *   **Tools:** Create standard Python tools (`tools/ledger_tools.py`):
        *   `execute_paper_trade(action, token_address, amount_usd, current_price, reason)`: Inserts a row and updates the balance. Returns success/failure.
        *   `get_current_balance()`: Returns the latest `balance_usd`.
        *   `get_portfolio()`: Returns current token holdings.
        *   `reset_ledger(reason)`: Inserts a RESET row, setting `balance_usd` back to $10.

*   **Reset Logic:**
    *   The cron job prompt will instruct the agent: "If `get_current_balance()` returns <= 0 or >= 100,000, immediately call `reset_ledger(reason)` to restart the simulation."
    *   Because the ledger is backed by SQLite, it provides ACID guarantees, ensuring the simulated $10 starting capital and subsequent trades are tracked securely and accurately without race conditions across cron ticks.

---

## 4. Self-Improvement (The Risk Managers)

**Requirement:** How does Hermes dynamically update its `SKILL.md` files? Map out how the agent can rewrite its own narrative/meta rules based on the social data it ingests.

**Hermes Architecture Analysis:**
Hermes implements procedural memory through its Skills System (`tools/skill_manager_tool.py`).

*   **Skill Structure:** Skills are directories inside `~/.hermes/skills/` (e.g., `meme-trading/SKILL.md`). The `SKILL.md` contains YAML frontmatter (name, description) and a Markdown body with instructions, procedures, and rules.
*   **Skill Injection:** When the LLM calls a tool, or based on semantic relevance, the contents of relevant `SKILL.md` files are injected into the system prompt (`agent/prompt_builder.py`). This dictates the agent's behavior for that session.
*   **Dynamic Updating (`tools/skill_manager_tool.py`):**
    *   The `skill_manage` tool exposes actions to the LLM: `create`, `edit`, `patch`, `delete`.
    *   `patch`: Uses fuzzy find-and-replace (`tools/fuzzy_match.py`) to safely replace specific sections of a `SKILL.md` file without rewriting the whole thing.
    *   `edit`: Replaces the entire `SKILL.md` file atomically.

**Blueprint for Trading Company:**

*   **Initial Setup:** Create a core skill `meme-trading-strategy`. The `SKILL.md` will contain the initial meta-rules:
    ```markdown
    ---
    name: meme-trading-strategy
    description: Core rules for the Meme Coin Trading Company simulation.
    ---
    # Trading Rules
    1. If Twitter sentiment > 0.8 and liquidity > $50k, allocate 10% of portfolio.
    2. Cut losses at -20%.
    3. Take profit at +50%.
    ```
*   **The Review Cycle (Self-Improvement):**
    *   Implement a separate scheduled cron job (e.g., "Daily Review" running every 24 hours).
    *   **Prompt:** "Analyze the recent trades in the `trading_ledger` against the historical social sentiment data. Identify any trading rules in `meme-trading-strategy` that are consistently losing money or missing opportunities. Propose updated rules and use `skill_manage(action='patch')` to update the `SKILL.md` file."
    *   **Execution:** The agent will read the ledger, read the sentiment history, deduce that "Rule 1" is failing because sentiment is often manipulated. It will construct a `skill_manage` call:
        ```json
        {
          "action": "patch",
          "name": "meme-trading-strategy",
          "old_string": "1. If Twitter sentiment > 0.8 and liquidity > $50k, allocate 10% of portfolio.",
          "new_string": "1. If Twitter sentiment > 0.8, check for bot activity. If bot probability < 0.2 and liquidity > $100k, allocate 5% of portfolio."
        }
        ```
*   **Application:** Because the `SKILL.md` is updated on disk, the *next* time the 5-minute Trading Loop cron job runs, it will load the updated `SKILL.md` into its system prompt. The agent has successfully rewritten its own meta-rules autonomously.