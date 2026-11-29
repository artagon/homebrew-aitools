#!/usr/bin/env bats
# Bats behavior, Bash 3.2/5+ compatibility, and ShellCheck suite for
# Formula/qmd.rb's bundled opt-in `bin/qmd-setup` helper.
#
# Extracts the exact `qmd-setup` script from Formula/qmd.rb and exercises every
# CLI option in isolated `$BATS_TEST_TMPDIR` homes with zero touches to real `~`.

setup_file() {
  bats_require_minimum_version 1.5.0
  QMD_REPO_ROOT="${BATS_REPO_ROOT:-$(cd "${BATS_TEST_DIRNAME}/.." && pwd -P)}"
  export QMD_REPO_ROOT

  QMD_BASH32="${BATS_BASH32:-/bin/bash}"
  QMD_HAS_BASH32=0
  if [[ -x "${QMD_BASH32}" ]] && "${QMD_BASH32}" -c '(( BASH_VERSINFO[0] == 3 ))' 2>/dev/null; then
    QMD_HAS_BASH32=1
  fi
  if [[ "$(uname -s)" == "Darwin" ]] && [[ "${QMD_HAS_BASH32}" -ne 1 ]]; then
    echo "macOS Bash 3.2 interpreter not found or invalid: ${QMD_BASH32}" >&2
    return 1
  fi
  export QMD_BASH32 QMD_HAS_BASH32

  QMD_MODERN_BASH="${BATS_MODERN_BASH:-}"
  if [[ -z "${QMD_MODERN_BASH}" ]]; then
    local candidate=""
    for candidate in /opt/homebrew/bin/bash /usr/local/bin/bash "$(command -v bash)"; do
      if [[ -x "${candidate}" ]] && "${candidate}" -c '(( BASH_VERSINFO[0] >= 5 ))' 2>/dev/null; then
        QMD_MODERN_BASH="${candidate}"
        break
      fi
    done
  fi
  if [[ -z "${QMD_MODERN_BASH}" ]] || [[ ! -x "${QMD_MODERN_BASH}" ]] || ! "${QMD_MODERN_BASH}" -c '(( BASH_VERSINFO[0] >= 5 ))' 2>/dev/null; then
    echo "Modern Bash 5+ interpreter not found or invalid: ${QMD_MODERN_BASH:-unset}" >&2
    return 1
  fi
  export QMD_MODERN_BASH

  QMD_RUBY_BIN="$(command -v ruby || true)"
  if [[ -z "${QMD_RUBY_BIN}" ]] && command -v brew >/dev/null 2>&1; then
    QMD_RUBY_BIN="$(brew --repo)/Library/Homebrew/vendor/portable-ruby/current/bin/ruby"
  fi
  if [[ -z "${QMD_RUBY_BIN}" ]] || [[ ! -x "${QMD_RUBY_BIN}" ]]; then
    echo "ruby is required to extract qmd-setup from Formula/qmd.rb" >&2
    return 1
  fi
  export QMD_RUBY_BIN

  QMD_EXTRACTED_SCRIPT="${BATS_FILE_TMPDIR}/qmd-setup"
  "${QMD_RUBY_BIN}" - "${QMD_REPO_ROOT}/Formula/qmd.rb" "${QMD_EXTRACTED_SCRIPT}" <<'RUBY'
formula_path, out_path = ARGV
source = File.read(formula_path)

header_m = source.match(/qmd_setup_header\s*=\s*<<~SH\n(.*?)\n[ \t]*SH\n/m)
body_m = source.match(/qmd_setup_body\s*=\s*<<~'SH'\n(.*?)\n[ \t]*SH\n/m)
abort("Could not extract qmd_setup_header/qmd_setup_body from #{formula_path}") unless header_m && body_m

def dedent(text)
  lines = text.lines
  indent = lines.reject { |line| line.strip.empty? }.map { |line| line[/\A */].length }.min || 0
  lines.map { |line| line.sub(/\A {0,#{indent}}/, "") }.join
end

header = dedent(header_m[1])
header = header.gsub('#{opt_bin}', "/opt/homebrew/opt/qmd/bin")
header = header.gsub('#{node_bin}', "/opt/homebrew/opt/node/bin/node")
header = header.gsub('#{opt_libexec}', "/opt/homebrew/opt/qmd/libexec")
header = header.gsub('#{opt_pkgshare}', "/opt/homebrew/opt/qmd/share/qmd")
header = header.gsub('#{HOMEBREW_PREFIX}', "/opt/homebrew")

body = dedent(body_m[1])
File.write(out_path, "#{header}\n#{body}")
RUBY
  chmod 0755 "${QMD_EXTRACTED_SCRIPT}"
  export QMD_EXTRACTED_SCRIPT
}

setup() {
  if [[ "${BATS_TEST_DESCRIPTION}" == *"(bash 3.2):"* ]] && [[ "${QMD_HAS_BASH32:-0}" -ne 1 ]]; then
    skip "macOS Bash 3.2 interpreter is not installed on $(uname -s)"
  fi

  TEST_ROOT="${BATS_TEST_TMPDIR}/case"
  TEST_HOME="${TEST_ROOT}/home"
  TEST_TMP="${TEST_ROOT}/tmp"
  TEST_BIN="${TEST_ROOT}/bin"
  TEST_PKGSHARE="${TEST_ROOT}/share/qmd"
  TEST_LOG="${TEST_ROOT}/calls.log"
  mkdir -p "${TEST_HOME}" "${TEST_TMP}" "${TEST_BIN}" "${TEST_PKGSHARE}/skills/qmd"
  : >"${TEST_LOG}"

  printf -- '---\nname: qmd\n---\n# QMD Skill\n' >"${TEST_PKGSHARE}/skills/qmd/SKILL.md"
  export TEST_ROOT TEST_HOME TEST_TMP TEST_BIN TEST_PKGSHARE TEST_LOG
}

setup_isolated_bin() {
  local shell_bin="$1"
  local fake_os="${2:-Darwin}"
  local fake_memsize="${3:-34359738368}"
  local cmd="" resolved=""

  for cmd in basename dirname mkdir grep rm ln mktemp mv chmod cat cp readlink id env; do
    resolved="$(command -v "${cmd}")"
    ln -sf "${resolved}" "${TEST_BIN}/${cmd}"
  done
  ln -sf "${shell_bin}" "${TEST_BIN}/bash"
  ln -sf "${QMD_RUBY_BIN}" "${TEST_BIN}/ruby"

  cat >"${TEST_BIN}/uname" <<EOF
#!/bin/sh
printf '%s\n' "${fake_os}"
EOF
  chmod 0755 "${TEST_BIN}/uname"

  cat >"${TEST_BIN}/sysctl" <<EOF
#!/bin/sh
if [ "\${1:-}" = "-n" ] && [ "\${2:-}" = "hw.memsize" ]; then
  printf '%s\n' "${fake_memsize}"
  exit 0
fi
exit 1
EOF
  chmod 0755 "${TEST_BIN}/sysctl"

  if [[ -x "/usr/bin/plutil" ]]; then
    ln -sf "/usr/bin/plutil" "${TEST_BIN}/plutil"
  else
    cat >"${TEST_BIN}/plutil" <<'EOF'
#!/bin/sh
if [ "${1:-}" = "-lint" ] && [ -f "${2:-}" ]; then
  grep -q '^<?xml version="1.0"' "${2}" && grep -q '<plist version="1.0">' "${2}" && grep -q '</plist>' "${2}"
  exit $?
fi
exit 1
EOF
    chmod 0755 "${TEST_BIN}/plutil"
  fi

  cat >"${TEST_BIN}/launchctl" <<'EOF'
#!/bin/sh
printf 'launchctl' >>"${TEST_LOG}"
for arg in "$@"; do
  printf ' %s' "${arg}" >>"${TEST_LOG}"
done
printf '\n' >>"${TEST_LOG}"
EOF
  chmod 0755 "${TEST_BIN}/launchctl"

  TEST_QMD_STUB="${TEST_BIN}/qmd-stub"
  cat >"${TEST_QMD_STUB}" <<'EOF'
#!/bin/sh
printf 'qmd CI=%s KEEP=%s ARGS=%s\n' "${CI-<unset>}" "${QMD_METAL_KEEP_RESIDENCY-<unset>}" "$*" >>"${TEST_LOG}"
EOF
  chmod 0755 "${TEST_QMD_STUB}"
  export TEST_QMD_STUB
}

run_qmd_setup() {
  local shell_bin="$1"
  shift
  env -i \
    HOME="${TEST_HOME}" \
    PATH="${TEST_BIN}" \
    LC_ALL=C \
    TMPDIR="${TEST_TMP}" \
    TEST_LOG="${TEST_LOG}" \
    QMD_SETUP_QMD_BIN="${TEST_QMD_STUB}" \
    QMD_SETUP_NODE_BIN="${TEST_QMD_NODE_BIN:-${TEST_ROOT}/missing-node}" \
    QMD_SETUP_LIBEXEC="${TEST_QMD_LIBEXEC:-${TEST_ROOT}/missing-libexec}" \
    QMD_PKGSHARE="${TEST_PKGSHARE}" \
    QMD_SETUP_HOMEBREW_BIN="/opt/homebrew/bin" \
    "${shell_bin}" "${QMD_EXTRACTED_SCRIPT}" "$@"
}

case_cli_validation_and_readonly() {
  local shell_bin="$1"
  setup_isolated_bin "${shell_bin}" "Darwin"

  # No args -> usage, exit 0, zero files created.
  run run_qmd_setup "${shell_bin}"
  [ "${status}" -eq 0 ]
  [[ "${output}" == *"Usage: qmd-setup"* ]]
  [ -z "$(ls -A "${TEST_HOME}")" ]

  # --help and --print-mcp (default and custom port).
  run run_qmd_setup "${shell_bin}" --help
  [ "${status}" -eq 0 ]
  [[ "${output}" == *"--model-profile"* ]]

  run run_qmd_setup "${shell_bin}" --print-mcp
  [ "${status}" -eq 0 ]
  [[ "${output}" == *"http://127.0.0.1:8181/mcp"* ]]
  [[ "${output}" == *"${TEST_QMD_STUB}"* ]]

  run run_qmd_setup "${shell_bin}" --print-mcp --port 8199
  [ "${status}" -eq 0 ]
  [[ "${output}" == *"http://127.0.0.1:8199/mcp"* ]]

  # --list lists all 9 CLIs without mutating anything.
  run run_qmd_setup "${shell_bin}" --list
  [ "${status}" -eq 0 ]
  local cli=""
  for cli in claude codex agy kimi grok copilot opencode gemini qwen; do
    printf '%s\n' "${output}" | grep -Eq "^[[:space:]]*${cli}[[:space:]]+not found[[:space:]]+"
  done
  [ -z "$(ls -A "${TEST_HOME}")" ]

  # Strict validation rejects bad enums, ports, parallelism, refresh-interval, and combinations.
  run run_qmd_setup "${shell_bin}" --model-profile bogus
  [ "${status}" -eq 2 ]
  run run_qmd_setup "${shell_bin}" --model-profile
  [ "${status}" -eq 2 ]
  run run_qmd_setup "${shell_bin}" --print-mcp --port 80
  [ "${status}" -eq 2 ]
  run run_qmd_setup "${shell_bin}" --print-mcp --port 70000
  [ "${status}" -eq 2 ]
  run run_qmd_setup "${shell_bin}" --print-mcp --port 08181
  [ "${status}" -eq 2 ]
  run run_qmd_setup "${shell_bin}" --print-mcp --port abc
  [ "${status}" -eq 2 ]
  run run_qmd_setup "${shell_bin}" --print-mcp --parallelism 0
  [ "${status}" -eq 2 ]
  run run_qmd_setup "${shell_bin}" --print-mcp --parallelism 9
  [ "${status}" -eq 2 ]
  run run_qmd_setup "${shell_bin}" --print-mcp --refresh-interval 59
  [ "${status}" -eq 2 ]
  run run_qmd_setup "${shell_bin}" --install-launchagents --uninstall-launchagents
  [ "${status}" -eq 2 ]
  run run_qmd_setup "${shell_bin}" --claude
  [ "${status}" -eq 2 ]
  run run_qmd_setup "${shell_bin}" --port 8182
  [ "${status}" -eq 2 ]
  run run_qmd_setup "${shell_bin}" --unknown-flag
  [ "${status}" -eq 2 ]
  run run_qmd_setup "${shell_bin}" --print-mcp -- extra-arg
  [ "${status}" -eq 2 ]
  [ -z "$(ls -A "${TEST_HOME}")" ]
}

case_model_profile_yaml() {
  local shell_bin="$1"
  local use_node_yaml="$2"
  setup_isolated_bin "${shell_bin}" "Darwin"

  if [[ "${use_node_yaml}" -eq 1 ]]; then
    local node_bin="" qmd_libexec=""
    for node_bin in /opt/homebrew/opt/node/bin/node /usr/local/opt/node/bin/node "$(command -v node || true)"; do
      if [[ -n "${node_bin}" && -x "${node_bin}" ]]; then
        break
      fi
      node_bin=""
    done
    for qmd_libexec in /opt/homebrew/opt/qmd/libexec /usr/local/opt/qmd/libexec; do
      if [[ -f "${qmd_libexec}/lib/node_modules/@tobilu/qmd/package.json" ]]; then
        break
      fi
      qmd_libexec=""
    done
    if [[ -z "${node_bin}" || -z "${qmd_libexec}" ]]; then
      skip "Installed qmd Node/yaml runtime not present on host"
    fi
    TEST_QMD_NODE_BIN="${node_bin}"
    TEST_QMD_LIBEXEC="${qmd_libexec}"
  else
    TEST_QMD_NODE_BIN="${TEST_ROOT}/missing-node"
    TEST_QMD_LIBEXEC="${TEST_ROOT}/missing-libexec"
  fi

  local cfg="${TEST_HOME}/.config/qmd/index.yml"

  # 1. --dry-run does not create index.yml.
  run run_qmd_setup "${shell_bin}" --model-profile qwen3 --dry-run
  [ "${status}" -eq 0 ]
  [[ "${output}" == *"[dry-run]"* ]]
  [ ! -e "${cfg}" ]

  # 2. Fresh creation writes qwen3 profile + collections mapping.
  run run_qmd_setup "${shell_bin}" --model-profile qwen3
  [ "${status}" -eq 0 ]
  [ -f "${cfg}" ]
  grep -q 'hf:Qwen/Qwen3-Embedding-0.6B-GGUF/Qwen3-Embedding-0.6B-Q8_0.gguf' "${cfg}"
  grep -q 'hf:ggml-org/Qwen3-Reranker-0.6B-Q8_0-GGUF/qwen3-reranker-0.6b-q8_0.gguf' "${cfg}"
  grep -q 'hf:tobil/qmd-query-expansion-1.7B-gguf/qmd-query-expansion-1.7B-q4_k_m.gguf' "${cfg}"

  # 3. Updating existing index.yml preserves collections, context, ignore, global_context, and (in Node yaml) comments.
  cat >"${cfg}" <<'EOF'
# User top-level comment
global_context: "Personal knowledge base"
collections:
  notes:
    path: ~/notes
    pattern: "**/*.md"
    ignore:
      - ".obsidian/**"
    includeByDefault: true
    context:
      /: "Root notes context"
      /arch: "Architecture notes"
  skills:
    path: ~/Projects/skills
    pattern: "**/*.md"
    includeByDefault: false
EOF

  mkdir -p "${TEST_HOME}/.cache/qmd"
  : >"${TEST_HOME}/.cache/qmd/index.sqlite"

  run run_qmd_setup "${shell_bin}" --model-profile=default
  [ "${status}" -eq 0 ]
  [[ "${output}" == *"env -u CI -u QMD_METAL_KEEP_RESIDENCY"* ]]
  [[ "${output}" == *"embed -f --chunk-strategy auto"* ]]
  grep -q 'hf:ggml-org/embeddinggemma-300M-GGUF/embeddinggemma-300M-Q8_0.gguf' "${cfg}"
  grep -q 'Personal knowledge base' "${cfg}"
  grep -q 'Root notes context' "${cfg}"
  grep -q 'Architecture notes' "${cfg}"
  grep -q 'includeByDefault: false' "${cfg}"
  grep -q '\.obsidian/\*\*' "${cfg}"
  if [[ "${use_node_yaml}" -eq 1 ]]; then
    grep -q '# User top-level comment' "${cfg}"
  fi

  # 3b. Empty/null `models:` key is treated cleanly as absent and populated without error.
  cat >"${cfg}" <<'EOF'
models:
collections:
  notes:
    path: ~/notes
    pattern: "**/*.md"
EOF
  run run_qmd_setup "${shell_bin}" --model-profile qwen3
  [ "${status}" -eq 0 ]
  grep -q 'hf:Qwen/Qwen3-Embedding-0.6B-GGUF/Qwen3-Embedding-0.6B-Q8_0.gguf' "${cfg}"
  grep -q 'notes:' "${cfg}"

  # 4. Malformed YAML fails closed without corrupting original file.
  printf 'collections:\n  broken: [unterminated\n' >"${cfg}"
  local before_bad=""
  before_bad="$(cat "${cfg}")"
  run run_qmd_setup "${shell_bin}" --model-profile qwen3
  [ "${status}" -ne 0 ]
  [ "$(cat "${cfg}")" = "${before_bad}" ]

  # 5. Non-mapping root YAML fails closed.
  printf -- '- item1\n- item2\n' >"${cfg}"
  run run_qmd_setup "${shell_bin}" --model-profile qwen3
  [ "${status}" -ne 0 ]
  grep -q -- '- item1' "${cfg}"
}

case_pull_and_doctor() {
  local shell_bin="$1"
  setup_isolated_bin "${shell_bin}" "Darwin"

  # Dry-run must not invoke qmd.
  run env -i \
    HOME="${TEST_HOME}" \
    PATH="${TEST_BIN}" \
    LC_ALL=C \
    TMPDIR="${TEST_TMP}" \
    TEST_LOG="${TEST_LOG}" \
    CI="true" \
    QMD_METAL_KEEP_RESIDENCY="1" \
    QMD_SETUP_QMD_BIN="${TEST_QMD_STUB}" \
    QMD_PKGSHARE="${TEST_PKGSHARE}" \
    "${shell_bin}" "${QMD_EXTRACTED_SCRIPT}" --pull --doctor --dry-run
  [ "${status}" -eq 0 ]
  [ ! -s "${TEST_LOG}" ]

  # Real run unsets CI and QMD_METAL_KEEP_RESIDENCY and runs pull before doctor.
  run env -i \
    HOME="${TEST_HOME}" \
    PATH="${TEST_BIN}" \
    LC_ALL=C \
    TMPDIR="${TEST_TMP}" \
    TEST_LOG="${TEST_LOG}" \
    CI="true" \
    QMD_METAL_KEEP_RESIDENCY="1" \
    QMD_SETUP_QMD_BIN="${TEST_QMD_STUB}" \
    QMD_PKGSHARE="${TEST_PKGSHARE}" \
    "${shell_bin}" "${QMD_EXTRACTED_SCRIPT}" --pull --doctor
  [ "${status}" -eq 0 ]

  local expected=""
  expected="$(
    cat <<'EOF'
qmd CI=<unset> KEEP=<unset> ARGS=pull
qmd CI=<unset> KEEP=<unset> ARGS=doctor
EOF
  )"
  [ "$(cat "${TEST_LOG}")" = "${expected}" ]
}

case_install_skills() {
  local shell_bin="$1"
  setup_isolated_bin "${shell_bin}" "Darwin"

  # 1. --install-skills with zero CLIs detected defaults to ~/.agents/skills.
  run run_qmd_setup "${shell_bin}" --install-skills
  [ "${status}" -eq 0 ]
  [[ -L "${TEST_HOME}/.agents/skills/qmd" ]]
  [[ -f "${TEST_HOME}/.agents/skills/qmd/SKILL.md" ]]
  [[ -f "${TEST_HOME}/.agents/skills/.qmd-manifest-v1" ]]

  # 2. --install-skills --list lists CLIs without installing.
  rm -rf "${TEST_HOME}/.claude"
  run run_qmd_setup "${shell_bin}" --install-skills --claude --list
  [ "${status}" -eq 0 ]
  [[ ! -e "${TEST_HOME}/.claude" ]]

  # 2b. --install-skills --dry-run reports dry-run summary without mutating or claiming completion.
  run run_qmd_setup "${shell_bin}" --install-skills --claude --dry-run
  [ "${status}" -eq 0 ]
  [[ "${output}" == *"[dry-run] Would install QMD skills for 1 agent target(s)."* ]]
  [[ "${output}" != *"installation complete"* ]]
  [[ ! -e "${TEST_HOME}/.claude" ]]

  # 3. Install across all 9 explicit CLI targets.
  run run_qmd_setup "${shell_bin}" --install-skills \
    --claude --codex --agy --kimi --grok --copilot --opencode --gemini --qwen
  [ "${status}" -eq 0 ]

  local rel=""
  for rel in \
    ".claude/skills" \
    ".agents/skills" \
    ".gemini/antigravity-cli/skills" \
    ".kimi-code/skills" \
    ".grok/skills" \
    ".copilot/skills" \
    ".config/opencode/skills" \
    ".gemini/skills" \
    ".qwen/skills"; do
    [[ -L "${TEST_HOME}/${rel}/qmd" ]]
    [[ -f "${TEST_HOME}/${rel}/qmd/SKILL.md" ]]
    [[ -f "${TEST_HOME}/${rel}/.qmd-manifest-v1" ]]
    local target=""
    target="$(readlink "${TEST_HOME}/${rel}/qmd")"
    [[ "${target}" == /* ]]
  done

  # 4. Dry-run refuses non-symlink collision without mutating destination.
  rm -rf "${TEST_HOME}/.qwen/skills"
  mkdir -p "${TEST_HOME}/.qwen/skills/qmd"
  run run_qmd_setup "${shell_bin}" --install-skills --qwen --dry-run
  [ "${status}" -ne 0 ]
  [[ -d "${TEST_HOME}/.qwen/skills/qmd" && ! -L "${TEST_HOME}/.qwen/skills/qmd" ]]
  [[ ! -e "${TEST_HOME}/.qwen/skills/.qmd-manifest-v1" ]]

  # 5. Path traversal entry in .qmd-manifest-v1 never removes symlinks outside dest.
  mkdir -p "${TEST_ROOT}/victim-src"
  ln -s "${TEST_ROOT}/victim-src" "${TEST_HOME}/.claude/victim-link"
  printf 'skill=../victim-link\n' >>"${TEST_HOME}/.claude/skills/.qmd-manifest-v1"
  run run_qmd_setup "${shell_bin}" --install-skills --claude
  [ "${status}" -eq 0 ]
  [[ -L "${TEST_HOME}/.claude/victim-link" ]]
}

case_launchagents_macos_and_linux() {
  local shell_bin="$1"

  # 1. On Linux, --install-launchagents prints clean informative message and writes nothing.
  setup_isolated_bin "${shell_bin}" "Linux"
  run run_qmd_setup "${shell_bin}" --install-launchagents --no-load
  [ "${status}" -eq 0 ]
  [[ "${output}" == *"macOS-only"* ]]
  [[ ! -e "${TEST_HOME}/Library" ]]

  # 2. On macOS, verify RAM auto-sizing (<24 GiB -> 1, 24-48 GiB -> 2, >48 GiB -> 3) & explicit override.
  local mcp_plist="${TEST_HOME}/Library/LaunchAgents/com.artagon.qmd-mcp.plist"
  local refresh_plist="${TEST_HOME}/Library/LaunchAgents/com.artagon.qmd-refresh.plist"

  local spec="" mem="" want_p=""
  for spec in "17179869184:1" "25769803776:2" "34359738368:2" "51539607552:2" "68719476736:3"; do
    mem="${spec%%:*}"
    want_p="${spec#*:}"
    setup_isolated_bin "${shell_bin}" "Darwin" "${mem}"
    run run_qmd_setup "${shell_bin}" --install-launchagents --no-load
    [ "${status}" -eq 0 ]
    [ -f "${mcp_plist}" ]
    [ -f "${refresh_plist}" ]
    "${TEST_BIN}/plutil" -lint "${mcp_plist}"
    "${TEST_BIN}/plutil" -lint "${refresh_plist}"
    grep -A1 '<key>QMD_EMBED_PARALLELISM</key>' "${mcp_plist}" | grep -q "<string>${want_p}</string>"
    grep -A1 '<key>QMD_EMBED_PARALLELISM</key>' "${refresh_plist}" | grep -q "<string>${want_p}</string>"
  done

  # 3. Verify full plist contents, custom port/interval/parallelism, and launchctl bootstrap.
  setup_isolated_bin "${shell_bin}" "Darwin" "34359738368"
  : >"${TEST_LOG}"
  run run_qmd_setup "${shell_bin}" --install-launchagents --port 8282 --refresh-interval 900 --parallelism 4
  [ "${status}" -eq 0 ]
  grep -q '<string>127.0.0.1</string>' "${mcp_plist}"
  grep -q '<string>8282</string>' "${mcp_plist}"
  grep -q '<key>QMD_LLAMA_GPU</key>' "${mcp_plist}"
  grep -q '<key>QMD_EMBED_CONTEXT_SIZE</key>' "${mcp_plist}"
  grep -q '<key>QMD_RERANK_CONTEXT_SIZE</key>' "${mcp_plist}"
  grep -q '<key>QMD_EXPAND_CONTEXT_SIZE</key>' "${mcp_plist}"
  grep -q '<key>QMD_SQLITE_BUSY_TIMEOUT</key>' "${mcp_plist}"
  grep -q '<key>GGML_METAL_NO_RESIDENCY</key>' "${mcp_plist}"
  grep -q '<key>QMD_HOST</key>' "${mcp_plist}"
  grep -q '<string>-u</string>' "${mcp_plist}"
  grep -q '<string>CI</string>' "${mcp_plist}"
  grep -q '<string>QMD_METAL_KEEP_RESIDENCY</string>' "${mcp_plist}"
  run -1 grep -q '<key>CI</key>' "${mcp_plist}"
  run -1 grep -q '<key>QMD_METAL_KEEP_RESIDENCY</key>' "${mcp_plist}"
  run -1 grep -q '<key>QMD_CONFIG_DIR</key>' "${mcp_plist}"
  run -1 grep -q '<key>QMD_CONFIG_DIR</key>' "${refresh_plist}"
  grep -q '<integer>900</integer>' "${refresh_plist}"
  grep -A1 '<key>RunAtLoad</key>' "${refresh_plist}" | grep -q '<false/>'
  grep -A1 '<key>LowPriorityIO</key>' "${refresh_plist}" | grep -q '<true/>'
  grep -A1 '<key>Nice</key>' "${refresh_plist}" | grep -q '<integer>10</integer>'
  grep -q 'embed --chunk-strategy auto' "${refresh_plist}"
  grep -q 'launchctl bootout gui/.*/com.artagon.qmd-mcp' "${TEST_LOG}"
  grep -q 'launchctl bootstrap gui/.*com.artagon.qmd-mcp.plist' "${TEST_LOG}"
  grep -q 'launchctl bootout gui/.*/com.artagon.qmd-refresh' "${TEST_LOG}"
  grep -q 'launchctl bootstrap gui/.*com.artagon.qmd-refresh.plist' "${TEST_LOG}"

  # 3b. When QMD_CONFIG_DIR is set, both plists propagate QMD_CONFIG_DIR and pass plutil -lint.
  local custom_cfg_dir="${TEST_ROOT}/custom-qmd-cfg"
  mkdir -p "${custom_cfg_dir}"
  run env -i \
    HOME="${TEST_HOME}" \
    PATH="${TEST_BIN}" \
    LC_ALL=C \
    TMPDIR="${TEST_TMP}" \
    TEST_LOG="${TEST_LOG}" \
    QMD_CONFIG_DIR="${custom_cfg_dir}" \
    QMD_SETUP_QMD_BIN="${TEST_QMD_STUB}" \
    QMD_SETUP_NODE_BIN="${TEST_ROOT}/missing-node" \
    QMD_SETUP_LIBEXEC="${TEST_ROOT}/missing-libexec" \
    QMD_PKGSHARE="${TEST_PKGSHARE}" \
    QMD_SETUP_HOMEBREW_BIN="/opt/homebrew/bin" \
    "${shell_bin}" "${QMD_EXTRACTED_SCRIPT}" --install-launchagents --no-load
  [ "${status}" -eq 0 ]
  "${TEST_BIN}/plutil" -lint "${mcp_plist}"
  "${TEST_BIN}/plutil" -lint "${refresh_plist}"
  grep -A1 '<key>QMD_CONFIG_DIR</key>' "${mcp_plist}" | grep -q "<string>${custom_cfg_dir}</string>"
  grep -A1 '<key>QMD_CONFIG_DIR</key>' "${refresh_plist}" | grep -q "<string>${custom_cfg_dir}</string>"

  # 4. --uninstall-launchagents unloads and removes both plists.
  : >"${TEST_LOG}"
  run run_qmd_setup "${shell_bin}" --uninstall-launchagents
  [ "${status}" -eq 0 ]
  [ ! -e "${mcp_plist}" ]
  [ ! -e "${refresh_plist}" ]
  grep -q 'launchctl bootout gui/.*/com.artagon.qmd-mcp' "${TEST_LOG}"
  grep -q 'launchctl bootout gui/.*/com.artagon.qmd-refresh' "${TEST_LOG}"
}

case_tcc_guard() {
  local shell_bin="$1"
  local use_node_yaml="$2"
  setup_isolated_bin "${shell_bin}" "Darwin" "34359738368"

  if [[ "${use_node_yaml}" -eq 1 ]]; then
    local node_bin="" qmd_libexec=""
    for node_bin in /opt/homebrew/opt/node/bin/node /usr/local/opt/node/bin/node "$(command -v node || true)"; do
      if [[ -n "${node_bin}" && -x "${node_bin}" ]]; then
        break
      fi
      node_bin=""
    done
    for qmd_libexec in /opt/homebrew/opt/qmd/libexec /usr/local/opt/qmd/libexec; do
      if [[ -f "${qmd_libexec}/lib/node_modules/@tobilu/qmd/package.json" ]]; then
        break
      fi
      qmd_libexec=""
    done
    if [[ -z "${node_bin}" || -z "${qmd_libexec}" ]]; then
      skip "Installed qmd Node/yaml runtime not present on host"
    fi
    TEST_QMD_NODE_BIN="${node_bin}"
    TEST_QMD_LIBEXEC="${qmd_libexec}"
  else
    TEST_QMD_NODE_BIN="${TEST_ROOT}/missing-node"
    TEST_QMD_LIBEXEC="${TEST_ROOT}/missing-libexec"
  fi

  local cfg_dir="${TEST_HOME}/.config/qmd"
  local cfg="${cfg_dir}/index.yml"
  local mcp_plist="${TEST_HOME}/Library/LaunchAgents/com.artagon.qmd-mcp.plist"
  local refresh_plist="${TEST_HOME}/Library/LaunchAgents/com.artagon.qmd-refresh.plist"
  mkdir -p "${cfg_dir}"

  # 1. Safe paths including lookalike ~/Documents-archive pass TCC guard.
  cat >"${cfg}" <<EOF
collections:
  archive:
    path: ~/Documents-archive
    pattern: "**/*.md"
  notes:
    path: ${TEST_HOME}/notes
    pattern: "**/*.md"
EOF
  run run_qmd_setup "${shell_bin}" --install-launchagents --no-load
  [ "${status}" -eq 0 ]
  [ -f "${mcp_plist}" ]
  [ -f "${refresh_plist}" ]
  rm -f "${mcp_plist}" "${refresh_plist}"

  # 2. Every TCC path variant (including ancestors ~, $HOME, /, plus subdirs and opt-in collections) fails closed.
  local bad_path=""
  # Literal tilde paths are written into YAML to test qmd-setup's `~` expansion.
  # shellcheck disable=SC2088
  for bad_path in '~' "${TEST_HOME}" '/' '~/Documents' '~/Desktop/notes' "${TEST_HOME}/Downloads/inbox"; do
    cat >"${cfg}" <<EOF
collections:
  protected:
    path: "${bad_path}"
    pattern: "**/*.md"
    includeByDefault: false
EOF
    run run_qmd_setup "${shell_bin}" --install-launchagents --no-load
    [ "${status}" -ne 0 ]
    [[ "${output}" == *"TCC"* ]]
    [ ! -e "${refresh_plist}" ]
    [ ! -e "${mcp_plist}" ]
  done

  # 3. Symlink into $HOME/Documents is also caught by realpath check.
  mkdir -p "${TEST_HOME}/Documents/vault"
  ln -sfn "${TEST_HOME}/Documents/vault" "${TEST_HOME}/safe-looking-link"
  cat >"${cfg}" <<EOF
collections:
  aliased:
    path: ${TEST_HOME}/safe-looking-link
    pattern: "**/*.md"
EOF
  run run_qmd_setup "${shell_bin}" --install-launchagents --no-load
  [ "${status}" -ne 0 ]
  [[ "${output}" == *"TCC"* ]]
  [ ! -e "${refresh_plist}" ]

  # 4. --dry-run still enforces TCC guard.
  run run_qmd_setup "${shell_bin}" --install-launchagents --dry-run
  [ "${status}" -ne 0 ]
  [[ "${output}" == *"TCC"* ]]

  # 5. --skip-refresh bypasses TCC block and installs only com.artagon.qmd-mcp.plist.
  run run_qmd_setup "${shell_bin}" --install-launchagents --no-load --skip-refresh
  [ "${status}" -eq 0 ]
  [ -f "${mcp_plist}" ]
  [ ! -e "${refresh_plist}" ]
  rm -f "${mcp_plist}"

  # 6. --allow-tcc-paths overrides TCC block and installs both plists.
  run run_qmd_setup "${shell_bin}" --install-launchagents --no-load --allow-tcc-paths
  [ "${status}" -eq 0 ]
  [ -f "${mcp_plist}" ]
  [ -f "${refresh_plist}" ]
}

@test "shellcheck --enable=all and bash -n pass on extracted qmd-setup" {
  shellcheck --enable=all "${QMD_EXTRACTED_SCRIPT}"
  "${QMD_MODERN_BASH}" -n "${QMD_EXTRACTED_SCRIPT}"
  if [[ "${QMD_HAS_BASH32:-0}" -eq 1 ]]; then
    "${QMD_BASH32}" -n "${QMD_EXTRACTED_SCRIPT}"
  fi
}

@test "qmd-setup (bash 3.2): CLI validation, --help, --list, and --print-mcp" {
  case_cli_validation_and_readonly "${QMD_BASH32}"
}

@test "qmd-setup (bash 5+): CLI validation, --help, --list, and --print-mcp" {
  case_cli_validation_and_readonly "${QMD_MODERN_BASH}"
}

@test "qmd-setup (bash 3.2): --model-profile YAML updates with Ruby fallback preserve collections" {
  case_model_profile_yaml "${QMD_BASH32}" 0
}

@test "qmd-setup (bash 5+): --model-profile YAML updates with Ruby fallback preserve collections" {
  case_model_profile_yaml "${QMD_MODERN_BASH}" 0
}

@test "qmd-setup (bash 3.2): --model-profile YAML updates with Node yaml package preserve comments" {
  case_model_profile_yaml "${QMD_BASH32}" 1
}

@test "qmd-setup (bash 5+): --model-profile YAML updates with Node yaml package preserve comments" {
  case_model_profile_yaml "${QMD_MODERN_BASH}" 1
}

@test "qmd-setup (bash 3.2): --pull and --doctor unset CI and QMD_METAL_KEEP_RESIDENCY" {
  case_pull_and_doctor "${QMD_BASH32}"
}

@test "qmd-setup (bash 5+): --pull and --doctor unset CI and QMD_METAL_KEEP_RESIDENCY" {
  case_pull_and_doctor "${QMD_MODERN_BASH}"
}

@test "qmd-setup (bash 3.2): --install-skills across 9 CLIs, shared fallback, and safety guards" {
  case_install_skills "${QMD_BASH32}"
}

@test "qmd-setup (bash 5+): --install-skills across 9 CLIs, shared fallback, and safety guards" {
  case_install_skills "${QMD_MODERN_BASH}"
}

@test "qmd-setup (bash 3.2): LaunchAgents on Linux and macOS (RAM sizing, plutil, launchctl, uninstall)" {
  case_launchagents_macos_and_linux "${QMD_BASH32}"
}

@test "qmd-setup (bash 5+): LaunchAgents on Linux and macOS (RAM sizing, plutil, launchctl, uninstall)" {
  case_launchagents_macos_and_linux "${QMD_MODERN_BASH}"
}

@test "qmd-setup (bash 3.2): macOS TCC guard (Ruby fallback) blocks ancestors and TCC dirs and honors overrides" {
  case_tcc_guard "${QMD_BASH32}" 0
}

@test "qmd-setup (bash 5+): macOS TCC guard (Ruby fallback) blocks ancestors and TCC dirs and honors overrides" {
  case_tcc_guard "${QMD_MODERN_BASH}" 0
}

@test "qmd-setup (bash 3.2): macOS TCC guard (Node yaml) blocks ancestors and TCC dirs and honors overrides" {
  case_tcc_guard "${QMD_BASH32}" 1
}

@test "qmd-setup (bash 5+): macOS TCC guard (Node yaml) blocks ancestors and TCC dirs and honors overrides" {
  case_tcc_guard "${QMD_MODERN_BASH}" 1
}
