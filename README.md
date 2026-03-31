# skills-to-vscode

Sync Claude Code skills to GitHub Copilot (`~/.copilot/skills/`).

## What it does

- Copies **global skills** from `~/.claude/skills/` → `~/.copilot/skills/<name>/`
- Copies **plugin skills** from each installed plugin's `skills/` directory → `~/.copilot/skills/<plugin>:<skill>/`
- Uses content-based comparison (checksum), so files are only overwritten when actually changed
- Reports how many skills were copied, updated, skipped, and the total count in the destination

## Usage

```bash
bash sync-claude-skills.sh
```

Run it anytime to pick up new or updated skills. Example output:

```
[10:00:00] === Global skills ===
[10:00:00] Copied  : tavily
[10:00:00] === Plugin skills ===
[10:00:00] Copied  : superpowers:brainstorming
[10:00:00] Updated : minimax-skills:minimax-pdf
[10:00:00] === Done — Copied: 2, Updated: 1, Skipped: 38, Total in copilot: 41 ===
```

## Requirements

- macOS / Linux with `bash`, `rsync`, `python3`
- [Claude Code](https://claude.ai/code) with skills/plugins installed
- GitHub Copilot configured at `~/.copilot/`
