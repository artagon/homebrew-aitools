#!/bin/bash
# Self-contained, fail-open, zero-fork-fast-path PreToolUse guard for artagon-herdr.
# Zero external forks on 99%+ non-herdr commands; Bash 3.2+ and brew style compliant.
# Auto-detects Claude, Copilot v1 (toolName/toolArgs), Cursor (preToolUse), Codex (turn_id -> deny), and Gemini/Antigravity (BeforeTool/toolCall).
# shellcheck disable=SC2016,SC2310,SC2312

set -uo pipefail
export LC_ALL=C
trap '' PIPE

explicit_harness=""
while [[ $# -gt 0 ]]
do
  case "$1" in
    --harness)
      [[ $# -ge 2 ]] || exit 0
      case "$2" in
        claude | codex | cursor | copilot | gemini) explicit_harness="$2" ;;
        antigravity) explicit_harness="gemini" ;;
        *) ;;
      esac
      shift 2
      ;;
    *)
      shift
      ;;
  esac
done

[[ -t 0 ]] && exit 0

payload=""
truncated=0
read_rc=0
# LC_ALL=C ensures read -n 65537 and ${#payload} count exact bytes (even for UTF-8).
if [[ "${BASH_VERSINFO[0]}" -ge 4 ]]
then
  IFS= read -r -d '' -t 0.1 -n 65537 payload 2>/dev/null || read_rc=$?
else
  IFS= read -r -d '' -t 1 -n 65537 payload 2>/dev/null || read_rc=$?
fi

if [[ "${#payload}" -ge 65537 || "${read_rc}" -gt 128 ]]
then
  truncated=1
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
      else
        printf '{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"deny","permissionDecisionReason":"%s (Codex hooks do not support interactive ask; ask the user in chat for explicit approval first.)"}}\n' "${reason}"
      fi
      ;;
    gemini)
      printf '{"decision":"ask","reason":"%s"}\n' "${reason}"
      ;;
    cursor)
      printf '{"permission":"ask","user_message":"%s","agent_message":"%s"}\n' "${reason}" "${reason}"
      ;;
    copilot)
      printf '{"permissionDecision":"ask","permissionDecisionReason":"%s"}\n' "${reason}"
      ;;
    *)
      printf '{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"ask","permissionDecisionReason":"%s"}}\n' "${reason}"
      ;;
  esac
}

if [[ "${truncated}" -eq 1 ]]
then
  trunc_cli="${explicit_harness}"
  if [[ -z "${trunc_cli}" ]]
  then
    trunc_cli="claude"
    case "${payload}" in
      *'"turn_id"'*) trunc_cli="codex" ;;
      *'"BeforeTool"'* | *'"toolCall"'* | *'"hookEventName"'* | *'"conversationId"'* | *'"workspacePaths"'*) trunc_cli="gemini" ;;
      *'"cursor_version"'* | *'"preToolUse"'*) trunc_cli="cursor" ;;
      *'"toolArgs"'* | *'"toolName"'*) trunc_cli="copilot" ;;
      *) ;;
    esac
  fi
  emit_verdict "${trunc_cli}" "artagon-herdr: hook input exceeded 64 KiB before command inspection. Confirm this Herdr command explicitly."
  exit 0
fi

command -v jq >/dev/null 2>&1 || exit 0
us=$'\x1f'
parsed="$(
  jq -r '
    . | if type != "object" then halt_error(1) else . end
    | (if (.turn_id | type) == "string" and (.turn_id | length) > 0 then "codex" elif (.hook_event_name // "") == "BeforeTool" or (.toolCall | type) == "object" or (.hookEventName != null) or (.conversationId != null) or (.workspacePaths != null) then "gemini" elif (.cursor_version != null) or ((.hook_event_name // "") == "preToolUse") then "cursor" elif (.toolName != null) or (.toolArgs != null) then "copilot" else "claude" end) as $cli
    | (if (.tool_input | type) == "object" then (.tool_input.command // .tool_input.cmd // "") elif (.toolCall | type) == "object" and (.toolCall.args | type) == "object" then (.toolCall.args.CommandLine // .toolCall.args.command // "") elif (.toolArgs | type) == "object" then (.toolArgs.command // .toolArgs.cmd // "") elif (.toolArgs | type) == "string" then (try (.toolArgs | fromjson | if type == "object" then (.command // .cmd // "") else "" end) catch "") else "" end) as $cmd
    | if ($cmd | type) == "string" then "\($cli)\u001f\($cmd)" else "" end
  ' <<<"${payload}" 2>/dev/null
)" || exit 0
[[ -n "${parsed}" ]] || exit 0

cli="${parsed%%"${us}"*}"
[[ -n "${explicit_harness}" ]] && cli="${explicit_harness}"
cmd_text="${parsed#*"${us}"}"
[[ -n "${cmd_text}" ]] || exit 0

clean_word() {
  local w="$1"
  w="${w#\\}"
  while [[ "${w}" == \"* || "${w}" == \'* ]]
  do
    w="${w#[\"\']}"
  done
  while [[ "${w}" == *\" || "${w}" == *\' ]]
  do
    w="${w%[\"\']}"
  done
  CLEAN_WORD="${w#\\}"
}

HERDR_VERB=""
HERDR_EVAL_GUARD=""
CLEAN_WORD=""

match_guarded_subcommand_text() {
  local text="${1//[\"\'\\]/}"
  case "${text}" in
    *herdr*) ;;
    *) return 1 ;;
  esac
  case "${text}" in
    *"server stop"* | *"session stop"* | *"session delete"*)
      HERDR_EVAL_GUARD="server/session lifecycle"
      return 0
      ;;
    *"pane close"* | *"tab close"* | *"workspace close"*)
      HERDR_EVAL_GUARD="pane/tab/workspace close"
      return 0
      ;;
    *"pane send-keys"* | *"pane send-text"* | *"pane run"* | *"agent send-keys"* | *"agent prompt"*)
      HERDR_EVAL_GUARD="pane/agent input"
      return 0
      ;;
    *) return 1 ;;
  esac
}

parse_herdr_verb() {
  local segment="$1"
  local -a words=()
  local word="" base="" index=0 count=0 w1="" w2=""
  HERDR_VERB=""
  HERDR_EVAL_GUARD=""
  IFS=$' \t' read -r -a words <<<"${segment}" || true
  count="${#words[@]}"

  while [[ "${index}" -lt "${count}" ]]
  do
    clean_word "${words[${index}]}"
    word="${CLEAN_WORD}"
    base="${word##*/}"
    case "${base}" in
      [A-Za-z_]*=*)
        index=$((index + 1))
        ;;
      env)
        index=$((index + 1))
        while [[ "${index}" -lt "${count}" ]]
        do
          clean_word "${words[${index}]}"
          case "${CLEAN_WORD}" in
            -u | -C | -S | -P)
              index=$((index + 2))
              ;;
            -* | [A-Za-z_]*=*)
              index=$((index + 1))
              ;;
            *)
              break
              ;;
          esac
        done
        ;;
      sudo)
        index=$((index + 1))
        while [[ "${index}" -lt "${count}" ]]
        do
          clean_word "${words[${index}]}"
          case "${CLEAN_WORD}" in
            -u | -g | -C | -h | -p | -r | -t)
              index=$((index + 2))
              ;;
            -* | [A-Za-z_]*=*)
              index=$((index + 1))
              ;;
            *)
              break
              ;;
          esac
        done
        ;;
      timeout)
        index=$((index + 1))
        while [[ "${index}" -lt "${count}" ]]
        do
          clean_word "${words[${index}]}"
          case "${CLEAN_WORD}" in
            -k | -s | --signal | --kill-after)
              index=$((index + 2))
              ;;
            -*)
              index=$((index + 1))
              ;;
            *)
              # Consume mandatory duration argument.
              index=$((index + 1))
              break
              ;;
          esac
        done
        ;;
      nice)
        index=$((index + 1))
        while [[ "${index}" -lt "${count}" ]]
        do
          clean_word "${words[${index}]}"
          case "${CLEAN_WORD}" in
            -n)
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
        ;;
      command | exec | nohup | time | builtin)
        index=$((index + 1))
        while [[ "${index}" -lt "${count}" ]]
        do
          clean_word "${words[${index}]}"
          case "${CLEAN_WORD}" in
            -*)
              index=$((index + 1))
              ;;
            *)
              break
              ;;
          esac
        done
        ;;
      rtk)
        index=$((index + 1))
        if [[ "${index}" -lt "${count}" ]]
        then
          clean_word "${words[${index}]}"
          if [[ "${CLEAN_WORD}" == "proxy" ]]
          then
            index=$((index + 1))
          fi
        fi
        ;;
      -*)
        index=$((index + 1))
        ;;
      *)
        break
        ;;
    esac
  done

  [[ "${index}" -lt "${count}" ]] || return 0
  clean_word "${words[${index}]}"
  base="${CLEAN_WORD##*/}"

  # Conservative check when sh/bash/zsh/dash/ksh -c or eval wraps a guarded herdr command.
  case "${base}" in
    sh | bash | zsh | dash | ksh | eval)
      if match_guarded_subcommand_text "${segment}"
      then
        return 0
      fi
      return 0
      ;;
    herdr) ;;
    *)
      return 0
      ;;
  esac

  index=$((index + 1))
  while [[ "${index}" -lt "${count}" ]]
  do
    clean_word "${words[${index}]}"
    case "${CLEAN_WORD}" in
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
  clean_word "${words[${index}]}"
  w1="${CLEAN_WORD}"
  clean_word "${words[$((index + 1))]}"
  w2="${CLEAN_WORD}"
  HERDR_VERB="${w1} ${w2}"
}

nl=$'\n'
segments="${cmd_text//[;&|()\`]/${nl}}"
while IFS= read -r segment || [[ -n "${segment}" ]]
do
  parse_herdr_verb "${segment}"
  if [[ -n "${HERDR_EVAL_GUARD}" ]]
  then
    emit_verdict "${cli}" "artagon-herdr: shell wrapper invokes a guarded \`herdr\` (${HERDR_EVAL_GUARD}) command. Confirm this command explicitly."
    exit 0
  fi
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
