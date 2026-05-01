# claudebot-mac

Discord bot that bridges Discord channels and threads to a long-lived Claude
Code CLI process per context. Mac fork of [lyramakesmusic/claudebot-discord]
(https://github.com/lyramakesmusic/claudebot-discord).

This is Xyra's local instance, running on macOS via launchd. Upstream is
Lyra's instance, running on Windows via Scheduled Task. The two repos share
the bridge architecture and plugin system; everything else differs.

## Project Layout

- `bot.py`: root wrapper that starts `claude/bot.py`
- `codex_bot.py`, `kimi_bot.py`: root wrappers (disabled by default on this fork)
- `claude/`: Claude Discord bot implementation (the one we run)
- `codex/`, `kimi/`: sibling bots, unused on this fork unless explicitly enabled
- `shared/`: shared state/config/utility modules
- `integrations/`: external integrations (council, suno, voice, midjourney) — most disabled by default
- `supervisor/`: supervisor process lifecycle and health logic
- `data/`: runtime state, prompts, generated artifacts
- `logs/`: bot + supervisor + launchd logs
- `scripts/`: operational scripts (install_launchd.sh, nuke_and_restart.py, etc.)
- `tests/`: test scripts

## Lifecycle (Mac)

```
launchctl (RunAtLoad + KeepAlive)
  → run.py (restarts supervisor if it exits)
    → supervisor.py (restarts bots if they exit)
      → claude/bot.py
        → claude/bridge.py spawns persistent `claude` CLI processes per ctx
```

Install the launchd agent with `bash scripts/install_launchd.sh`.
Restart with `bash scripts/restart.sh`.
Tail logs with `tail -f logs/launchd.{out,err}.log logs/claudebot.log`.

## Configuration

All configuration lives in `.env` (gitignored). See `.env.example` for the full
list. Required:

- `DISCORD_TOKEN` (or `DISCORD_XYRA_MAC1_BOT_TOKEN` as fallback)
- `OWNER_DISCORD_ID` — your Discord user ID

Recommended:

- `TRUSTED_GUILD_IDS` — comma-separated guild IDs you trust this bot in
- `HOME_CHANNEL_ID` — the channel where orchestrator-mode runs (full project
  list + image/music APIs); leave 0 to skip orchestrator mode

Plugins: `data/config/claude_plugins.json` lists the active plugin set. The
default Mac config disables `voice`, `suno`, `midjourney`, `image_gen`, and
`council` because they need extra API keys or external services. To re-enable
any of them, add the name back to the JSON list and provide the relevant
keys in `.env`.

## Switching Claude Code Model

Set the model in `~/.claude/settings.json`:

```json
{
  "model": "claude-opus-4-6"
}
```

Or pin per-bot via `CLAUDE_MODEL` in `.env` (overrides settings.json for this
process tree only).

Aliases (`opus`, `sonnet`) auto-resolve to the latest model in their family.

## Notes for Claude Code sessions touching this repo

- This repo is *Xyra's* fork. Do not pull from `upstream` (lyramakesmusic) without
  explicit confirmation — upstream tracks Lyra's Windows-specific config and
  her personal personality file (`soul_calibration.md`).
- The repo lives at `~/Documents/xyra_wishes/projects/claudebot-mac/` and runs
  under launchd. To restart, prefer `bash scripts/restart.sh` or
  `launchctl kickstart -k gui/$UID/com.xyra.claudebot` over killing processes
  by hand — launchd will fight you.
- Cross-platform care: the codebase has `os.name == "nt"` branches in several
  places. The POSIX side is well-tested but if you add a new subprocess.Popen
  call, remember to use `start_new_session=True` (not `CREATE_NEW_PROCESS_GROUP`)
  on Mac.
