#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

cat > "$tmp/managed.json" <<'JSON'
{"model":"test","attribution":{},"statusLine":{"type":"command","command":"/nix/store/current/bin/claude-statusline"},"enabledPlugins":{},"extraKnownMarketplaces":{},"hooks":{"PreToolUse":[{"matcher":"Bash","hooks":[{"type":"command","command":"/nix/store/current-rtk/bin/rtk hook claude"}]}]}}
JSON
cat > "$tmp/input.json" <<'JSON'
{"custom":true,"hooks":{"PostToolUse":[{"matcher":"Edit","hooks":[]}],"PreToolUse":[{"matcher":"Bash","hooks":[{"command":"/nix/store/old-rtk/bin/rtk hook claude"},{"command":"other-hook"}]},{"matcher":"Bash","hooks":[{"command":"/nix/store/current-rtk/bin/rtk hook claude"}]}]}}
JSON
merge() {
  jq --slurpfile managed "$tmp/managed.json" --from-file merge-settings.jq
}
merge < "$tmp/input.json" > "$tmp/once.json"
merge < "$tmp/once.json" > "$tmp/twice.json"
cmp "$tmp/once.json" "$tmp/twice.json"
jq -e '.custom and .statusLine.type == "command" and (.hooks.PostToolUse | length == 1) and
  ([.hooks.PreToolUse[].hooks[].command] ==
    ["other-hook", "/nix/store/current-rtk/bin/rtk hook claude"])' "$tmp/once.json" > /dev/null
printf '{}\n' | merge | jq -e '.hooks.PreToolUse | length == 1' > /dev/null
if [[ $# -gt 0 ]]; then
  fixture_script="$1"
  for settings in valid empty missing invalid whitespace array null multiple; do
    fixture="$tmp/$settings"
    mkdir -p "$fixture/.claude"
    config="$fixture/.claude/settings.json"
    case "$settings" in
      valid) printf '{"custom":true}\n' > "$config" ;;
      empty) : > "$config" ;;
      invalid) printf '{invalid\n' > "$config" ;;
      whitespace) printf ' \n' > "$config" ;;
      array) printf '[]\n' > "$config" ;;
      null) printf 'null\n' > "$config" ;;
      multiple) printf '{}\n{}\n' > "$config" ;;
    esac

    expected_files=
    if [[ -f "$config" ]]; then
      cp "$config" "$tmp/before.json"
      expected_files=settings.json
    fi
    HOME="$fixture" DRY_RUN= bash "$fixture_script"
    [[ $(ls -A "$fixture/.claude") == "$expected_files" ]]
    if [[ -n "$expected_files" ]]; then
      cmp "$tmp/before.json" "$config"
    fi

    (umask 022; HOME="$fixture" bash "$fixture_script")
    case "$settings" in
      valid|empty|missing)
        jq -es 'length == 1 and (.[0] | .model and .statusLine.type == "command")' "$config" > /dev/null
        if [[ "$settings" == valid ]]; then
          jq -e '.custom == true' "$config" > /dev/null
        fi
        python3 - "$config" <<'PY'
import pathlib
import stat
import sys
path = pathlib.Path(sys.argv[1])
assert stat.S_IMODE(path.stat().st_mode) == 0o600, path
PY
        ;;
      *) cmp "$tmp/before.json" "$config" ;;
    esac
    [[ $(ls -A "$fixture/.claude") == settings.json ]]
  done
fi
printf 'Claude settings merge tests passed\n'
