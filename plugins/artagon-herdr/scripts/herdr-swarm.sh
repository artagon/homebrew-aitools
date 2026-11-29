#!/bin/bash
# scripts/herdr-swarm.sh: front door for owned agent swarms, messaging, and
# session tracking on Herdr. Bash 3.2+ compatible.
# See scripts/lib/herdr_swarm.sh for the library contract.
# shellcheck disable=SC2310,SC2312

set -euo pipefail

script_dir="${BASH_SOURCE[0]%/*}"
if [[ "${script_dir}" == "${BASH_SOURCE[0]}" ]]
then
  script_dir="."
fi
script_dir="$(cd -- "${script_dir}" && pwd -P)"
# shellcheck source=plugins/artagon-herdr/scripts/lib/herdr_swarm.sh
source "${script_dir}/lib/herdr_swarm.sh"

# The envelope of every message names this path so that an agent can reply.
export HERDR_SWARM_FRONT_DOOR="${script_dir}/${BASH_SOURCE[0]##*/}"

trap 'herdr_swarm::cleanup_handler' EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

usage() {
  printf '%s\n' \
    'Usage:' \
    '  herdr-swarm.sh [--herdr-session NAME] [--state-dir DIR] [--confined] <command> [args]' \
    '' \
    'Lifecycle:' \
    '  doctor [--agents SPEC]' \
    '  spawn <SWARM> --agents SPEC [--layout tabs|tiled] [--cwd DIR] [--start-timeout MS]' \
    '        [--no-brief] [--eval-descriptor PATH]' \
    '        SPEC e.g. claude=2:opus@xhigh,codex=1:gpt-6-luna,kimi=1,grok=1,agy=1' \
    '        Each agent gets one briefing: its name, its peers, and how swarm' \
    '        messages work. A claude agent loads it at launch as an instruction' \
    '        file. Other kinds get it as a notice, which an agent may not take as' \
    '        the operator'\''s word. Without a briefing an agent may not act on a' \
    '        peer message.' \
    '  brief <SWARM> [AGENT] [--wait] [--timeout MS]   send the briefing as a notice' \
    '  cleanup <SWARM> [--dry-run] [--force] [--forget]' \
    '        exit 3 when ownership cannot be proven, 5 while an agent is active;' \
    '        --forget marks the record stopped and changes nothing in Herdr' \
    '  permission-rule <KIND>                print the rule that lets an agent of KIND (kimi)' \
    '        run the confined reply, tell, verify, and inbox for this state directory' \
    '        without a prompt. It prints text only; adding the rule is the' \
    '        operator'\''s step.' \
    '' \
    'Confined calls (--confined before reply, tell, verify, or inbox):' \
    '  The caller must be a proven agent of that swarm. A body file is read only' \
    '  from <state>/swarms/SWARM/outbox. --allow-busy is refused. Any other' \
    '  command is a usage error.' \
    '' \
    'Messaging (AGENT is a full name, KIND-N, a kind that occurs once, or "operator"):' \
    '  send <SWARM> <AGENT> (--file PATH | --text TEXT | -) [--subject TEXT]' \
    '       [--reply-to MSG] [--wait] [--timeout MS] [--allow-busy] [--dry-run]' \
    '  tell <SWARM> <AGENT> ...              same as send; the calling pane is the sender' \
    '  ask <SWARM> <AGENT> ...               send, wait, then require a DONE or CHANGES answer' \
    '  broadcast <SWARM> (--file PATH | --text TEXT | -) [--kind KIND] [send options]' \
    '  reply <SWARM> <MSG> (--file PATH | --text TEXT | -) [--status DONE|BLOCKED|CHANGES]' \
    '  verify <SWARM> <MSG> <NONCE>          exit 0 when the front door logged this message;' \
    '        prints its stored body file. It does not prove who sent it.' \
    '  inbox <SWARM> [AGENT] [--json]' \
    '  wait <SWARM> <AGENT> [--message MSG] [--until STATE]... [--timeout MS]' \
    '  read <SWARM> <AGENT> [--lines N] [--source visible|recent|recent-unwrapped]' \
    '' \
    'Tracking:' \
    '  status <SWARM> [--json]' \
    '  list [--json]' \
    '  sessions [--json]' \
    '  snapshot <SWARM> [--lines N]' \
    '  rebind <SWARM> [--dry-run]            accept restored panes after a server restart;' \
    '        needs the same agent name, pane id, and native session id' \
    '' \
    'Session selection:' \
    '  Inside a Herdr pane the inherited session is used. Outside Herdr, spawn and' \
    '  doctor need --herdr-session NAME ("default" names the default session).' \
    '  Later commands read the session from the run record.' \
    '' \
    'Exit codes:' \
    '  0 ok, 3 ownership unproven, 4 agent blocked, 5 agent busy, 6 timeout or' \
    '  unverified, 7 partial, 64 usage, 65 bad record, 66 missing input,' \
    '  69 herdr or jq unavailable, 73 cannot write state, 75 record locked,' \
    '  78 no session selected.' \
    '' \
    'Environment:' \
    '  HERDR_SWARM_SESSION, HERDR_SWARM_STATE_DIR (default <project>/.herdr-swarm),' \
    '  HERDR_SWARM_PROJECT_ROOT, HERDR_SWARM_HERDR_BIN (default herdr),' \
    '  HERDR_SWARM_INLINE_LIMIT (characters sent inline, default 1500).'
}

fail_usage() {
  printf 'herdr-swarm: error: %s\n' "$*" >&2
  return 64
}

# need_value OPTION COUNT — fail when an option has no value.
need_value() {
  if (($2 < 2))
  then
    fail_usage "$1 requires a value"
  fi
}

# Shared message options, filled by parse_message_options.
msg_body_kind=""
msg_body_value=""
msg_from=""
msg_subject=""
msg_reply_to=""
msg_wait=0
msg_timeout=600000
msg_allow_busy=0
msg_dry_run=0
msg_kind=""
msg_status="DONE"
# Every option that was given, so that a command can refuse one it ignores.
msg_seen=""

parse_message_options() {
  while (($# > 0))
  do
    msg_seen="${msg_seen} $1"
    case "$1" in
      --file)
        need_value "$1" $# || return
        msg_body_kind="file"
        msg_body_value="$2"
        shift 2
        ;;
      --text)
        need_value "$1" $# || return
        msg_body_kind="text"
        msg_body_value="$2"
        shift 2
        ;;
      -)
        msg_body_kind="stdin"
        shift
        ;;
      --from)
        need_value "$1" $# || return
        msg_from="$2"
        shift 2
        ;;
      --subject)
        need_value "$1" $# || return
        msg_subject="$2"
        shift 2
        ;;
      --reply-to)
        need_value "$1" $# || return
        msg_reply_to="$2"
        shift 2
        ;;
      --timeout)
        need_value "$1" $# || return
        msg_timeout="$2"
        shift 2
        ;;
      --kind)
        need_value "$1" $# || return
        msg_kind="$2"
        shift 2
        ;;
      --status)
        need_value "$1" $# || return
        msg_status="$2"
        shift 2
        ;;
      --wait)
        msg_wait=1
        shift
        ;;
      --allow-busy)
        msg_allow_busy=1
        shift
        ;;
      --dry-run)
        msg_dry_run=1
        shift
        ;;
      *)
        fail_usage "unknown option: $1"
        return
        ;;
    esac
  done
}

main() {
  local command swarm agent json=0 confined=0
  while (($# > 0))
  do
    case "$1" in
      --confined)
        confined=1
        shift
        ;;
      --herdr-session)
        need_value "$1" $# || return
        export HERDR_SWARM_SESSION="$2"
        shift 2
        ;;
      --herdr-session=*)
        export HERDR_SWARM_SESSION="${1#--herdr-session=}"
        shift
        ;;
      --state-dir)
        need_value "$1" $# || return
        export HERDR_SWARM_STATE_DIR="$2"
        shift 2
        ;;
      --state-dir=*)
        export HERDR_SWARM_STATE_DIR="${1#--state-dir=}"
        shift
        ;;
      *) break ;;
    esac
  done

  command="${1:-}"
  shift || true
  case "${command}" in
    -h | --help | help | "")
      usage
      return 0
      ;;
    *) ;;
  esac
  herdr_swarm::init || return
  # A confined call is the form that an agent CLI can be allowed to run
  # without a prompt, so it reaches the four agent commands and nothing else.
  if ((confined == 1))
  then
    case "${command}" in
      reply | tell | verify | inbox) herdr_swarm::confine ;;
      *)
        fail_usage "a confined call runs reply, tell, verify, or inbox only"
        return
        ;;
    esac
  fi

  case "${command}" in
    doctor)
      local spec=""
      while (($# > 0))
      do
        case "$1" in
          --agents)
            need_value "$1" $# || return
            spec="$2"
            shift 2
            ;;
          *)
            fail_usage "unknown doctor option: $1"
            return
            ;;
        esac
      done
      herdr_swarm::doctor "${spec}"
      ;;
    spawn)
      local spec="" layout="tabs" cwd="" start_timeout=60000 brief=1 eval_descriptor=""
      swarm=""
      while (($# > 0))
      do
        case "$1" in
          --agents)
            need_value "$1" $# || return
            spec="$2"
            shift 2
            ;;
          --no-brief)
            brief=0
            shift
            ;;
          --eval-descriptor)
            need_value "$1" $# || return
            eval_descriptor="$2"
            brief=0
            shift 2
            ;;
          --layout)
            need_value "$1" $# || return
            layout="$2"
            shift 2
            ;;
          --cwd)
            need_value "$1" $# || return
            cwd="$2"
            shift 2
            ;;
          --start-timeout)
            need_value "$1" $# || return
            start_timeout="$2"
            shift 2
            ;;
          -*)
            fail_usage "unknown spawn option: $1"
            return
            ;;
          *)
            if [[ -n "${swarm}" ]]
            then
              fail_usage "spawn accepts one SWARM"
              return
            fi
            swarm="$1"
            shift
            ;;
        esac
      done
      if [[ -z "${swarm}" || -z "${spec}" ]]
      then
        fail_usage "spawn requires SWARM and --agents SPEC"
        return
      fi
      herdr_swarm::spawn "${swarm}" "${spec}" "${layout}" "${cwd}" "${start_timeout}" "${brief}" "${eval_descriptor}"
      ;;
    brief)
      local brief_wait=0 brief_timeout=120000
      swarm=""
      agent=""
      while (($# > 0))
      do
        case "$1" in
          --wait)
            brief_wait=1
            shift
            ;;
          --timeout)
            need_value "$1" $# || return
            brief_timeout="$2"
            shift 2
            ;;
          -*)
            fail_usage "unknown brief option: $1"
            return
            ;;
          *)
            if [[ -z "${swarm}" ]]
            then
              swarm="$1"
            elif [[ -z "${agent}" ]]
            then
              agent="$1"
            else
              fail_usage "brief accepts SWARM and one AGENT"
              return
            fi
            shift
            ;;
        esac
      done
      [[ -n "${swarm}" ]] || {
        fail_usage "brief requires SWARM"
        return
      }
      herdr_swarm::brief "${swarm}" "${agent}" "${brief_wait}" "${brief_timeout}"
      ;;
    verify)
      if (($# != 3))
      then
        fail_usage "verify requires SWARM MSG NONCE"
        return
      fi
      herdr_swarm::verify "$1" "$2" "$3"
      ;;
    permission-rule)
      if (($# != 1))
      then
        fail_usage "permission-rule requires one KIND"
        return
      fi
      herdr_swarm::permission_rule "$1"
      ;;
    cleanup)
      local dry_run=0 force=0 forget=0
      swarm="${1:-}"
      shift || true
      while (($# > 0))
      do
        case "$1" in
          --dry-run)
            dry_run=1
            shift
            ;;
          --force)
            force=1
            shift
            ;;
          --forget)
            forget=1
            shift
            ;;
          *)
            fail_usage "unknown cleanup option: $1"
            return
            ;;
        esac
      done
      [[ -n "${swarm}" ]] || {
        fail_usage "cleanup requires SWARM"
        return
      }
      herdr_swarm::cleanup "${swarm}" "${dry_run}" "${force}" "${forget}"
      ;;
    send | tell | ask)
      if (($# < 2))
      then
        fail_usage "${command} requires SWARM AGENT and a message body"
        return
      fi
      swarm="$1"
      agent="$2"
      shift 2
      parse_message_options "$@" || return
      if [[ "${command}" == "ask" ]]
      then
        herdr_swarm::ask "${swarm}" "${agent}" "${msg_body_kind}" "${msg_body_value}" \
          "${msg_from}" "${msg_subject}" "${msg_reply_to}" 1 "${msg_timeout}" \
          "${msg_allow_busy}" "${msg_dry_run}"
        return
      fi
      herdr_swarm::send "${swarm}" "${agent}" "${msg_body_kind}" "${msg_body_value}" \
        "${msg_from}" "${msg_subject}" "${msg_reply_to}" "${msg_wait}" "${msg_timeout}" \
        "${msg_allow_busy}" "${msg_dry_run}"
      ;;
    broadcast)
      if (($# < 1))
      then
        fail_usage "broadcast requires SWARM and a message body"
        return
      fi
      swarm="$1"
      shift
      parse_message_options "$@" || return
      herdr_swarm::broadcast "${swarm}" "${msg_kind}" "${msg_body_kind}" "${msg_body_value}" \
        "${msg_from}" "${msg_subject}" "${msg_reply_to}" "${msg_wait}" "${msg_timeout}" \
        "${msg_allow_busy}" "${msg_dry_run}"
      ;;
    reply)
      if (($# < 2))
      then
        fail_usage "reply requires SWARM MSG and a message body"
        return
      fi
      swarm="$1"
      agent="$2"
      shift 2
      parse_message_options "$@" || return
      # An answer is written at once. An option that promises a preview or a
      # wait would be ignored, so it is refused.
      local option
      for option in ${msg_seen}
      do
        case "${option}" in
          --file | --text | - | --status) ;;
          *)
            fail_usage "reply does not take ${option}"
            return
            ;;
        esac
      done
      herdr_swarm::reply "${swarm}" "${agent}" "${msg_status}" "${msg_body_kind}" "${msg_body_value}"
      ;;
    inbox)
      swarm="${1:-}"
      shift || true
      agent=""
      while (($# > 0))
      do
        case "$1" in
          --json)
            json=1
            shift
            ;;
          -*)
            fail_usage "unknown inbox option: $1"
            return
            ;;
          *)
            agent="$1"
            shift
            ;;
        esac
      done
      [[ -n "${swarm}" ]] || {
        fail_usage "inbox requires SWARM"
        return
      }
      herdr_swarm::inbox "${swarm}" "${agent}" "${json}"
      ;;
    wait)
      local timeout=600000 message=""
      local -a until_states=()
      if (($# < 2))
      then
        fail_usage "wait requires SWARM AGENT"
        return
      fi
      swarm="$1"
      agent="$2"
      shift 2
      while (($# > 0))
      do
        case "$1" in
          --timeout)
            need_value "$1" $# || return
            timeout="$2"
            shift 2
            ;;
          --message)
            need_value "$1" $# || return
            message="$2"
            shift 2
            ;;
          --until)
            need_value "$1" $# || return
            case "$2" in
              idle | working | blocked | done | unknown) ;;
              *)
                fail_usage "--until must be idle, working, blocked, done, or unknown"
                return
                ;;
            esac
            until_states[${#until_states[@]}]="$2"
            shift 2
            ;;
          *)
            fail_usage "unknown wait option: $1"
            return
            ;;
        esac
      done
      herdr_swarm::wait "${swarm}" "${agent}" "${timeout}" "${message}" \
        ${until_states[@]+"${until_states[@]}"}
      ;;
    read)
      local lines=120 source="recent-unwrapped"
      if (($# < 2))
      then
        fail_usage "read requires SWARM AGENT"
        return
      fi
      swarm="$1"
      agent="$2"
      shift 2
      while (($# > 0))
      do
        case "$1" in
          --lines)
            need_value "$1" $# || return
            lines="$2"
            shift 2
            ;;
          --source)
            need_value "$1" $# || return
            source="$2"
            shift 2
            ;;
          *)
            fail_usage "unknown read option: $1"
            return
            ;;
        esac
      done
      herdr_swarm::read "${swarm}" "${agent}" "${lines}" "${source}"
      ;;
    status)
      swarm=""
      while (($# > 0))
      do
        case "$1" in
          --json)
            json=1
            shift
            ;;
          -*)
            fail_usage "unknown status option: $1"
            return
            ;;
          *)
            if [[ -n "${swarm}" ]]
            then
              fail_usage "status accepts one SWARM"
              return
            fi
            swarm="$1"
            shift
            ;;
        esac
      done
      [[ -n "${swarm}" ]] || {
        fail_usage "status requires SWARM"
        return
      }
      herdr_swarm::status "${swarm}" "${json}"
      ;;
    list | sessions)
      while (($# > 0))
      do
        case "$1" in
          --json)
            json=1
            shift
            ;;
          *)
            fail_usage "unknown ${command} option: $1"
            return
            ;;
        esac
      done
      if [[ "${command}" == "list" ]]
      then
        herdr_swarm::list "${json}"
      else
        herdr_swarm::sessions "${json}"
      fi
      ;;
    rebind)
      local dry_run=0
      swarm=""
      # An option that is not understood must never turn a preview into the
      # real thing.
      while (($# > 0))
      do
        case "$1" in
          --dry-run)
            dry_run=1
            shift
            ;;
          -*)
            fail_usage "unknown rebind option: $1"
            return
            ;;
          *)
            if [[ -n "${swarm}" ]]
            then
              fail_usage "rebind accepts one SWARM"
              return
            fi
            swarm="$1"
            shift
            ;;
        esac
      done
      [[ -n "${swarm}" ]] || {
        fail_usage "rebind requires SWARM"
        return
      }
      herdr_swarm::rebind "${swarm}" "${dry_run}"
      ;;
    snapshot)
      local lines=400
      swarm="${1:-}"
      shift || true
      while (($# > 0))
      do
        case "$1" in
          --lines)
            need_value "$1" $# || return
            lines="$2"
            shift 2
            ;;
          *)
            fail_usage "unknown snapshot option: $1"
            return
            ;;
        esac
      done
      [[ -n "${swarm}" ]] || {
        fail_usage "snapshot requires SWARM"
        return
      }
      herdr_swarm::snapshot "${swarm}" "${lines}"
      ;;
    *)
      printf 'herdr-swarm: unknown command: %s\n' "${command}" >&2
      usage >&2
      return 64
      ;;
  esac
}

main "$@"
