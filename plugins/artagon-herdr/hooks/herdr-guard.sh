#!/bin/bash
# Self-contained, fail-open, zero-fork-fast-path PreToolUse guard for artagon-herdr.
# Zero external forks on 99%+ non-herdr commands; Bash 3.2+ and brew style compliant.
# Auto-detects Claude/Copilot/Cursor, Codex (turn_id -> deny), and Gemini (BeforeTool/toolCall).
# shellcheck disable=SC2016,SC2310,SC2312

set -uo pipefail
trap '' PIPE

[[ -t 0 ]] && exit 0

payload=""
truncated=0
if [[ "${BASH_VERSINFO[0]}" -ge 4 ]]
then
  IFS= read -r -d '' -t 0.1 -n 65536 payload 2>/dev/null || true
else
  IFS= read -r -d '' -t 1 -n 65536 payload 2>/dev/null || true
fi

if [[ "${#payload}" -ge 65536 ]]
then
  peek=""
  IFS= read -r -d '' -t 1 -n 1 peek 2>/dev/null || true
  [[ -n "${peek}" ]] && truncated=1
fi
[[ -n "${payload}" || "${truncated}" -eq 1 ]] || exit 0

# Fast path (0 forks): skip jq when payload cannot reference herdr (including \u escapes).
if [[ "${truncated}" -eq 0 ]]
then
  case "${payload}" in
    *herdr* | *\\u*) ;;
    *) exit 0 ;;
  esac
fi

emit_verdict() {
  local cli="$1"
  local reason="$2"
  local ask_fallback="${HERDR_GUARD_ASK_FALLBACK:-deny}"
  case "${cli}" in
    codex)
      if [[ "${ask_fallback}" == "allow" ]]
      then
        return 0
      elif [[ "${ask_fallback}" == "native-ask" ]]
      then
        printf '{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"ask","permissionDecisionReason":"%s"}}\n' "${reason}"
      else
        printf '{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"deny","permissionDecisionReason":"%s (Codex hooks do not support interactive ask; ask the user in chat for explicit approval first.)"}}\n' "${reason}"
      fi
      ;;
    gemini)
      printf '{"decision":"ask","reason":"%s"}\n' "${reason}"
      ;;
    *)
      printf '{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"ask","permissionDecisionReason":"%s"}}\n' "${reason}"
      ;;
  esac
}

if [[ "${truncated}" -eq 1 ]]
then
  trunc_cli="claude"
  case "${payload}" in
    *'"turn_id"'*) trunc_cli="codex" ;;
    *'"BeforeTool"'* | *'"toolCall"'*) trunc_cli="gemini" ;;
    *) ;;
  esac
  emit_verdict "${trunc_cli}" "artagon-herdr: hook input exceeded 64 KiB before command inspection. Confirm this Herdr command explicitly."
  exit 0
fi

command -v jq >/dev/null 2>&1 || exit 0
us=$'\x1f'
parsed="$(
  jq -r '
    . | if type != "object" then halt_error(1) else . end
    | (if (.turn_id | type) == "string" and (.turn_id | length) > 0 then "codex" elif (.hook_event_name // "") == "BeforeTool" or (.toolCall | type) == "object" then "gemini" else "claude" end) as $cli
    | (if (.tool_input | type) == "object" then (.tool_input.command // .tool_input.cmd // "") elif (.toolCall | type) == "object" and (.toolCall.args | type) == "object" then (.toolCall.args.CommandLine // .toolCall.args.command // "") else "" end) as $cmd
    | if ($cmd | type) == "string" then "\($cli)\u001f\($cmd)" else "" end
  ' <<<"${payload}" 2>/dev/null
)" || exit 0
[[ -n "${parsed}" ]] || exit 0

cli="${parsed%%"${us}"*}"
cmd_text="${parsed#*"${us}"}"
[[ -n "${cmd_text}" ]] || exit 0

HERDR_VERB=""
parse_herdr_verb() {
  local segment="$1"
  local -a words=()
  local word="" index=0 count=0
  HERDR_VERB=""
  IFS=$' \t' read -r -a words <<<"${segment}" || true
  count="${#words[@]}"
  while [[ "${index}" -lt "${count}" ]]
  do
    word="${words[${index}]}"
    case "${word}" in
      [A-Za-z_]*=* | env | command | exec | sudo | nohup | time | rtk | -*)
        index=$((index + 1))
        ;;
      proxy)
        if [[ "${index}" -gt 0 && "${words[$((index - 1))]}" == "rtk" ]]
        then
          index=$((index + 1))
        else
          break
        fi
        ;;
      *)
        break
        ;;
    esac
  done
  [[ "${index}" -lt "${count}" ]] || return 0
  word="${words[${index}]}"
  word="${word#[\"\']}"
  word="${word%[\"\']}"
  [[ "${word##*/}" == "herdr" ]] || return 0
  index=$((index + 1))
  while [[ "${index}" -lt "${count}" ]]
  do
    case "${words[${index}]}" in
      --session | --machine | --remote | --remote-keybindings)
        index=$((index + 2))
        ;;
      -*)
        index=$((index + 1))
        ;;
      *)
        break
        ;;
    esac
  done
  [[ $((index + 1)) -lt "${count}" ]] || return 0
  HERDR_VERB="${words[${index}]} ${words[$((index + 1))]}"
}

nl=$'\n'
segments="${cmd_text//[;&|()\`]/${nl}}"
while IFS= read -r segment || [[ -n "${segment}" ]]
do
  parse_herdr_verb "${segment}"
  [[ -n "${HERDR_VERB}" ]] || continue
  case "${HERDR_VERB}" in
    "server stop" | "session stop" | "session delete")
      emit_verdict "${cli}" "artagon-herdr: \`herdr ${HERDR_VERB}\` ends every agent and pane that it holds. Run it only when the user asked for exactly this."
      exit 0
      ;;
    "pane close" | "tab close" | "workspace close")
      emit_verdict "${cli}" "artagon-herdr: \`herdr ${HERDR_VERB}\` can close the user's own work. Close swarm panes with \`herdr-swarm.sh cleanup\`, which proves ownership."
      exit 0
      ;;
    "pane send-keys" | "pane send-text" | "pane run" | "agent send-keys" | "agent prompt")
      emit_verdict "${cli}" "artagon-herdr: \`herdr ${HERDR_VERB}\` types into a pane and can answer an agent's approval dialog. Send to swarm agents with \`herdr-swarm.sh send\`."
      exit 0
      ;;
    *) ;;
  esac
done <<<"${segments}"
exit 0
