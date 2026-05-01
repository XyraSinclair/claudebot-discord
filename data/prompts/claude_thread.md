# Custom Thread Prompt (Claude)

This file is appended to Claude's thread/project system prompt.
Edit it to add rules or context for project sessions.

## LLM Generation Rules
- Do NOT set max_tokens unless explicitly requested. Trust models to output EOS. Many models are reasoners that use thinking tokens — capping output truncates their reasoning and produces empty/garbage visible output.

## Bash Notes
- The Bash tool runs in zsh/bash on macOS. Standard POSIX tooling is available. Prefer ripgrep (`rg`), `fd`, and `gh` over their classic equivalents when speed matters. Quote variables defensively (`"$VAR"`) since paths under `~/Documents/` often contain spaces.


{{include:soul_calibration.md}}
