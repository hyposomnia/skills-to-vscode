#!/usr/bin/env bash
# sync-claude-skills.sh
# Syncs Claude Code skills to ~/.copilot/skills/
# - Global skills: ~/.claude/skills/<name>/ → ~/.copilot/skills/<name>/
# - Plugin skills: <plugin_installPath>/skills/<name>/ → ~/.copilot/skills/<plugin>:<name>/

set -euo pipefail

CLAUDE_DIR="${HOME}/.claude"
COPILOT_SKILLS_DIR="${HOME}/.copilot/skills"
PLUGINS_JSON="${CLAUDE_DIR}/plugins/installed_plugins.json"

copied=0
updated=0
skipped=0

log() { echo "[$(date '+%H:%M:%S')] $*"; }

# Sync a skill dir src → dst. Overwrites if content differs.
sync_skill() {
    local src="$1"
    local dst="$2"
    local label="$3"

    [[ -d "$src" ]] || return 0

    if [[ -d "$dst" ]]; then
        # Check if anything changed (--itemize-changes lists changed files)
        if rsync -a --checksum --itemize-changes "$src/" "$dst/" | grep -qE '^[^.]'; then
            log "Updated : $label"
            ((updated++)) || true
        else
            ((skipped++)) || true
        fi
    else
        rsync -a "$src/" "$dst/"
        log "Copied  : $label"
        ((copied++)) || true
    fi
}

mkdir -p "${COPILOT_SKILLS_DIR}"

# ── 1. Global skills: ~/.claude/skills/*/
log "=== Global skills ==="
if [[ -d "${CLAUDE_DIR}/skills" ]]; then
    for skill_dir in "${CLAUDE_DIR}/skills"/*/; do
        [[ -d "$skill_dir" ]] || continue
        skill_name="$(basename "$skill_dir")"
        sync_skill "$skill_dir" "${COPILOT_SKILLS_DIR}/${skill_name}" "$skill_name"
    done
else
    log "No global skills dir found at ${CLAUDE_DIR}/skills"
fi

# ── 2. Plugin skills from installed_plugins.json
log "=== Plugin skills ==="
if [[ ! -f "$PLUGINS_JSON" ]]; then
    log "No installed_plugins.json found, skipping plugin skills"
else
    # Parse JSON: emit "<plugin_name>\t<installPath>" lines (deduplicated by installPath)
    _plugin_entries="$(python3 - "$PLUGINS_JSON" <<'PYEOF'
import json, sys

with open(sys.argv[1]) as f:
    data = json.load(f)

seen_paths = set()
for plugin_key, installs in data.get("plugins", {}).items():
    plugin_name = plugin_key.split("@")[0]
    for install in installs:
        path = install.get("installPath", "")
        if path and path not in seen_paths:
            seen_paths.add(path)
            print(f"{plugin_name}\t{path}")
PYEOF
)"
    while IFS=$'\t' read -r plugin_name install_path; do
        skills_dir="${install_path}/skills"
        [[ -d "$skills_dir" ]] || continue

        for skill_dir in "${skills_dir}"/*/; do
            [[ -d "$skill_dir" ]] || continue
            skill_name="$(basename "$skill_dir")"
            label="${plugin_name}:${skill_name}"
            dst="${COPILOT_SKILLS_DIR}/${label}"
            sync_skill "$skill_dir" "$dst" "$label"
        done
    done <<< "$_plugin_entries"
fi

total=$(find "${COPILOT_SKILLS_DIR}" -mindepth 1 -maxdepth 1 -type d | wc -l | tr -d ' ')
log "=== Done — Copied: ${copied}, Updated: ${updated}, Skipped: ${skipped}, Total in copilot: ${total} ==="
