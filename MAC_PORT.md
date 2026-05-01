# Mac Port — Status & Handoff

This is the Mac fork of [lyramakesmusic/claudebot-discord](https://github.com/lyramakesmusic/claudebot-discord).
Cloned to `~/Documents/xyra_wishes/projects/claudebot-mac/`. Branch `mac`, fork
at https://github.com/XyraSinclair/claudebot-discord.

The bot is ready to run. Discord login succeeds (401 with a fake token, which
is the right failure mode). All Lyra-isms have been replaced with env-driven
config, and the launchd setup replaces the Windows Scheduled Task.

---

## What's done

- **Forked** lyramakesmusic/claudebot-discord → XyraSinclair/claudebot-discord. `upstream` remote points at Lyra's repo so you can pull useful upstream commits later if you want.
- **Cross-platform check:** the bridge (`claude/bridge.py`) and lockfile (`shared/lockfile.py`) and watchdog (`shared/watchdog.py`) and supervisor already had POSIX branches. SIGINT replaces CTRL_BREAK_EVENT, fcntl.flock replaces CreateMutexW. No changes needed in those files.
- **Windows-only scripts:** `scripts/restart.ps1` and `scripts/kill_bots.ps1` deleted. `scripts/setup_scheduled_task.py`, `install_task.py`, `fix_scheduled_task.py` stubbed to point at the Mac install path. `scripts/nuke_and_restart.py` ported to use launchd kickstart on Mac.
- **launchd:** `scripts/com.xyra.claudebot.plist.template` + `scripts/install_launchd.sh` + `scripts/uninstall_launchd.sh` + `scripts/restart.sh`.
- **Env-driven config:** `OWNER_DISCORD_ID`, `TRUSTED_GUILD_IDS`, `HOME_CHANNEL_ID`, `MJ_CHANNEL_ID`, `MJ_GUILD_ID`. All Lyra's hardcoded IDs replaced.
- **Token compatibility:** `claude/bot.py` reads `DISCORD_TOKEN` first, falls back to `DISCORD_XYRA_MAC1_BOT_TOKEN` — your existing `.env` line at `~/Documents/xyra_wishes/.env` will Just Work.
- **Plugin shape:** `data/config/claude_plugins.json` enables only safe plugins (`upload`, `project_mgmt`, `memories`, `reminders`, `research`, `system_stats`). `voice`, `suno`, `midjourney`, `image_gen`, `council` are off by default.
- **Dependencies:** `pyproject.toml` slimmed down. The 2GB voice stack (torch, kokoro, faster-whisper, onnxruntime, etc.) moved to `[voice]` extras. Pillow moved to `[midjourney]` extras. `uv sync` now installs only the core ~20 packages.
- **Boot path verified:** `python bot.py` reaches `discord.http.static_login()` and gets an `Improper token has been passed.` error from Discord — exactly the right failure mode given a fake token.

---

## What you need to do (3 manual steps)

### 1. Get your Discord identifiers

In Discord (desktop app), enable Developer Mode if it's not already on:
**User Settings → Advanced → Developer Mode → ON**.

Then:

- **Your user ID:** right-click your name in any chat → **Copy User ID**.
- **Your server ID:** right-click the server icon in the left sidebar → **Copy Server ID**.
- **Your home channel ID** (optional, only for orchestrator mode): right-click the channel name → **Copy Channel ID**.

### 2. Add 3 lines to `~/Documents/xyra_wishes/.env`

Open that existing `.env` file (which already has `DISCORD_XYRA_MAC1_BOT_TOKEN`) and append:

```bash
OWNER_DISCORD_ID=<paste your user ID>
TRUSTED_GUILD_IDS=<paste your server ID>
HOME_CHANNEL_ID=<paste your home channel ID, or leave blank>
```

You don't need to add `DISCORD_TOKEN` — the bot reads `DISCORD_XYRA_MAC1_BOT_TOKEN` as a fallback.

If you'd rather keep the bot's `.env` separate from the rest of `xyra_wishes`, copy `.env.example` to `~/Documents/xyra_wishes/projects/claudebot-mac/.env` and fill in there. python-dotenv will find whichever is closest.

### 3. Invite the bot to your Discord server

Go to https://discord.com/developers/applications, click your bot's app, and:

- **Bot tab:** make sure these intents are ON:
  - `MESSAGE CONTENT INTENT`
  - `SERVER MEMBERS INTENT`
- **OAuth2 → URL Generator:**
  - Scopes: `bot` + `applications.commands`
  - Bot Permissions: `Send Messages`, `Read Message History`, `Manage Messages`, `Embed Links`, `Attach Files`, `Add Reactions`, `Use Slash Commands`, `Manage Threads` (and `Connect` + `Speak` if you ever enable voice)
  - Copy the generated URL, paste it in your browser, pick your server, **Authorize**.

### 4. Install the launchd agent

```bash
cd ~/Documents/xyra_wishes/projects/claudebot-mac
bash scripts/install_launchd.sh
```

This creates `~/Library/LaunchAgents/com.xyra.claudebot.plist` with your current paths baked in, then `bootstrap`s it. The bot starts immediately and will auto-restart at every login or on crash.

### 5. Verify

```bash
# Should show "state = running" and a recent PID
launchctl print gui/$(id -u)/com.xyra.claudebot | head -20

# Logs (each one tells you something different):
tail -f logs/launchd.out.log     # raw stdout/stderr from the supervisor process tree
tail -f logs/claudebot.log       # what claude/bot.py is doing
tail -f logs/supervisor.log      # supervisor's restart decisions
```

Then in your Discord server, `@your-bot-name hello` — it should reply via Claude Code.

---

## Operating it day-to-day

| What | Command |
|------|---------|
| Restart cleanly | `bash scripts/restart.sh` |
| Stop temporarily | `launchctl bootout gui/$(id -u)/com.xyra.claudebot` |
| Start again | `bash scripts/install_launchd.sh` (idempotent) |
| Uninstall completely | `bash scripts/uninstall_launchd.sh` |
| Nuclear: kill everything + restart | `python scripts/nuke_and_restart.py` |
| See what's running | `python scripts/check_procs.py` |
| Tail launchd output | `tail -f logs/launchd.{out,err}.log` |
| Tail bot output | `tail -f logs/claudebot.log` |

---

## Re-enabling the optional integrations later

The bot is intentionally lean by default. To turn anything back on:

### Image generation (Gemini via OpenRouter)

1. Get an OpenRouter API key. Add to `.env`: `OPENROUTER_API_KEY=...`
2. Add `"image_gen"` back to `data/config/claude_plugins.json`.
3. Restart: `bash scripts/restart.sh`.

### Multi-model council (GPT-5 + Gemini critics)

1. Same OpenRouter key as above.
2. Add `"council"` to `data/config/claude_plugins.json`.
3. Restart.

### Midjourney

1. `uv sync --extra midjourney` (installs Pillow).
2. Add to `.env`: `SELFBOT_TOKEN=...`, `MJ_GUILD_ID=...`, `MJ_CHANNEL_ID=...`. (You need a server you control where the MJ bot is invited.)
3. Add `"midjourney"` to `data/config/claude_plugins.json`.
4. Restart.

### Suno music

1. Get a Suno session cookie. Add to `.env`: `SUNO_COOKIE=...`
2. Add `"suno"` to `data/config/claude_plugins.json`.
3. Restart.

### Voice channels (heavy — installs torch, ~2GB)

1. `uv sync --extra voice`
2. Add to `.env`: `ELEVENLABS_API_KEY=...`, `ELEVENLABS_VOICE_ID=...`, `VOICE_CHANNEL_IDS=<comma-sep IDs>`, `VOICE_ALLOWED_USER_IDS=<comma-sep IDs>`.
3. Add `"voice"` to `data/config/claude_plugins.json`.
4. Restart.

### Adding the Codex or Kimi sibling bots

These are full second/third Discord apps that talk to `codex` or `kimi` CLIs instead of `claude`. The code is intact under `codex/` and `kimi/`. To run them you'd:

1. Register a separate Discord application + bot user for each.
2. Add `CODEX_DISCORD_TOKEN` (or `KIMI_DISCORD_TOKEN`) to `.env`.
3. Edit `supervisor/supervisor.py` to keep them in the bots dict (already there — they'll start automatically once the env vars exist and the binaries are on `PATH`).

You almost certainly don't want this. `/codex-consult` and `/kimi-consult` skills inside Claude Code already cover the cross-model use case better than full sibling Discord bots.

---

## Pulling upstream changes from Lyra later

```bash
cd ~/Documents/xyra_wishes/projects/claudebot-mac
git fetch upstream
git log mac..upstream/main --oneline   # see what's new upstream
git checkout -b mac-merge-$(date +%Y%m%d)
git merge upstream/main                  # cherry-pick what you want
```

Lyra's CLAUDE.md says the codebase is "production infrastructure" — that warning applies to *her* running instance, not your fork. You can do whatever you like here.

---

## Troubleshooting

**Bot doesn't connect after install.**
1. `tail logs/launchd.err.log` — startup errors land here.
2. `tail logs/claudebot.log` — Discord-side errors.
3. Confirm env: `launchctl print gui/$(id -u)/com.xyra.claudebot | grep -A20 environment`.
4. Confirm token: `grep DISCORD ~/Documents/xyra_wishes/.env`.

**Bot connects but doesn't respond to @mentions.**
- The bot only responds to **@mentions** or **direct replies to the bot**, not generic messages. By design.
- Check `MESSAGE CONTENT INTENT` is enabled in the Discord developer portal.
- Check `claude` CLI works in a shell: `claude --version`. The launchd plist sets PATH but if `claude` lives somewhere unusual, edit the plist's PATH (regenerate via `bash scripts/install_launchd.sh`).

**Bot keeps restarting.**
- `launchctl print gui/$(id -u)/com.xyra.claudebot | grep -E 'state|exit'` will show recent exit codes.
- ThrottleInterval is 10s, so a hot crashloop will at least be visible. Look in `logs/supervisor.log` for what's exiting.

**"Improper token has been passed."**
- Token is wrong / expired / revoked. Regenerate in the Discord developer portal and update `.env`. Then `bash scripts/restart.sh`.

**Want to disable launchd auto-start temporarily.**
```bash
launchctl bootout gui/$(id -u)/com.xyra.claudebot
# It will not come back until you reload it explicitly:
launchctl bootstrap gui/$(id -u) ~/Library/LaunchAgents/com.xyra.claudebot.plist
```

**Pillow / scipy ModuleNotFoundError on stdout at startup.**
- Expected. Those are the disabled-integration warnings (midjourney needs Pillow, voice needs scipy). The bot logs them as `WARNING ... disabled` and continues. They go away once you `uv sync --extra <name>` for the relevant integration.

---

## Architecture refresher

The thing that makes this bot powerful is `claude/bridge.py`. For each Discord
channel/thread you @mention the bot in, it spawns a long-lived `claude` CLI
process (running `claude -p --input-format stream-json --output-format
stream-json --resume <session>`). That process stays alive across messages,
preserving:

- Conversation history (Claude Code manages its own context)
- Tool state (mid-tool-call you can `@bot stop` and inject a follow-up)
- Cached prompt cache (no cold-start cost per message)

Each Discord thread maps to a folder under `~/Documents/`, which becomes
Claude's `cwd` for that session. So a Discord thread is effectively *a
project that Claude lives in*.

Plugins (under `plugins/`) hook into the `bot_action` JSON-block protocol.
When Claude emits a fenced block like:

````
```bot_action
{"action": "create_project", "name": "foo"}
```
````

…the bot extracts it, dispatches to the matching plugin, and feeds the
result back to Claude. That's how memory editing, project creation,
reminders, research bootstrapping, and all the optional integrations work.
