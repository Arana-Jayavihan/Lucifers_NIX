{ pkgs, ... }:

pkgs.writeShellScriptBin "claude-free" ''
  set -euo pipefail

  # Run Claude Code against the local FreeLLMAPI gateway (free models), with
  # proxies disabled like np-claude. Plain `claude` stays on Anthropic.
  #
  # Lean by default: free tiers cap tokens per minute and per day, and a stock
  # Claude Code request is ~30k tokens before you type anything (claude.ai
  # connectors, plugins, personal skills, 20+ tools). Lean mode sends ~8k.
  # CLAUDE_FREE_FULL=1 restores the full setup; CLAUDE_FREE_TOOLS overrides
  # the tool list.
  unset all_proxy http_proxy https_proxy rsync_proxy ftp_proxy \
        ALL_PROXY HTTP_PROXY HTTPS_PROXY RSYNC_PROXY FTP_PROXY

  jq=${pkgs.jq}/bin/jq
  url="''${FREELLMAPI_URL:-http://127.0.0.1:3001}"
  model="''${FREELLMAPI_MODEL:-auto}"
  key_file="''${FREELLMAPI_KEY_FILE:-''${XDG_CONFIG_HOME:-$HOME/.config}/freellmapi/api-key}"

  # The unified key is read at runtime so it never lands in the Nix store.
  key="''${FREELLMAPI_API_KEY:-}"
  if [ -z "$key" ]; then
    if [ ! -r "$key_file" ]; then
      echo "claude-free: no unified key. Copy it from the Keys page at $url" >&2
      echo "  into $key_file (chmod 600), or set FREELLMAPI_API_KEY." >&2
      exit 1
    fi
    key="$(tr -d '[:space:]' < "$key_file")"
  fi

  # Never send real Anthropic credentials to the gateway.
  unset ANTHROPIC_API_KEY FREELLMAPI_API_KEY

  export ANTHROPIC_BASE_URL="$url"
  export ANTHROPIC_AUTH_TOKEN="$key"
  export ANTHROPIC_MODEL="$model"
  export ANTHROPIC_DEFAULT_OPUS_MODEL="$model"
  export ANTHROPIC_DEFAULT_SONNET_MODEL="$model"
  export ANTHROPIC_DEFAULT_HAIKU_MODEL="$model"
  export CLAUDE_CODE_ENABLE_GATEWAY_MODEL_DISCOVERY=1
  # Auto mode's server-side review only runs on Anthropic's models; 0 makes
  # Claude Code use its own classifier requests through the gateway instead.
  export CLAUDE_CODE_AUTO_MODE_SERVER="''${CLAUDE_CODE_AUTO_MODE_SERVER:-0}"
  # Claude Code asks for 32000 output tokens; several free providers (Groq)
  # reject anything above 16384, and Cloudflare budgets against it.
  export CLAUDE_CODE_MAX_OUTPUT_TOKENS="''${CLAUDE_CODE_MAX_OUTPUT_TOKENS:-16384}"

  # Tell Claude Code the routed model's real context window (the gateway
  # publishes it per model) so it compacts in time and stops warning that it
  # does not recognise the model. The header goes via stdin to keep the key
  # out of the process list.
  if window="$(printf 'Authorization: Bearer %s\n' "$key" \
      | ${pkgs.curl}/bin/curl -fsS -m 3 -H @- "$url/v1/models" 2>/dev/null \
      | "$jq" -er --arg m "$model" \
          'first(.data[] | select(.id == $m) | .context_window // empty)')"; then
    export CLAUDE_CODE_AUTO_COMPACT_WINDOW="$window"
    export CLAUDE_CODE_MAX_CONTEXT_TOKENS="$window"
  else
    echo "claude-free: could not read model '$model' from $url" \
         "(is FreeLLMAPI running and the key valid?)" >&2
  fi

  lean_args=()
  if [ "''${CLAUDE_FREE_FULL:-0}" != 1 ]; then
    config_dir="''${CLAUDE_CONFIG_DIR:-$HOME/.claude}"

    # No claude.ai connectors and no other MCP servers.
    export ENABLE_CLAUDEAI_MCP_SERVERS=false

    # Session-only settings; nothing is written to settings.json. Hooks off,
    # every user-level plugin off, every personal skill off. A project's own
    # skills still load.
    skills="$(for f in "$config_dir"/skills/*/SKILL.md; do
        [ -f "$f" ] || continue
        name="$(sed -n '/^name:/{s/^name:[[:space:]]*//p;q}' "$f")"
        printf '%s\n' "''${name:-$(basename "$(dirname "$f")")}"
      done | "$jq" -R . | "$jq" -sc 'map({(.): "off"}) | add // {}')"
    plugins="$("$jq" -c '.enabledPlugins // {} | map_values(false)' \
      "$config_dir/settings.json" 2>/dev/null || echo '{}')"
    settings="$("$jq" -nc --argjson s "$skills" --argjson p "$plugins" \
      '{disableAllHooks: true, enabledPlugins: $p, skillOverrides: $s}')"

    # Core coding tools only. Unknown names are ignored, so the interactive-only
    # tools can stay listed. Agent (subagents) is left out on purpose: each
    # subagent multiplies requests against the free quotas.
    tools="''${CLAUDE_FREE_TOOLS:-Bash,Read,Edit,Write,Glob,Grep,WebFetch,WebSearch,Skill,AskUserQuestion,EnterPlanMode,ExitPlanMode}"

    lean_args=(--strict-mcp-config --settings "$settings" --tools "$tools")
  fi

  exec ${pkgs.claude-code}/bin/claude "''${lean_args[@]}" "$@"
''
