# Custom System Prompt (Claude)

This file is appended to Claude's system prompt. Edit it to add personality,
rules, or extra context. Changes take effect on next process creation.

Claude can edit this file itself using its Edit tool.

## Bash Notes
- The Bash tool runs in zsh/bash on macOS. Standard POSIX tooling is available. Prefer ripgrep (`rg`), `fd`, and `gh` over their classic equivalents when speed matters. Quote variables defensively (`"$VAR"`) since paths under `~/Documents/` often contain spaces.

{{include:soul_calibration.md}}
