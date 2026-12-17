#!/usr/bin/env bash
# Deterministically validate per-package Markdown cards (`docs/packages/<name>/{card,cask-card}.md`)
# against `docs/catalog/taxonomy.json`, `Formula/*.rb`, and `Casks/*.rb`, and assemble the
# card-driven catalog, taxonomy, Quick Start bundles, MCP reference, bundled pkgshare table,
# ABOUT.md capability domains, and docs/packages/README.md index.
#
# Target contract: Bash 3.2+ executable; macOS BSD + Linux GNU userland; requires awk, cmp, find, jq, mktemp, sort.
# Usage:
#   ./scripts/assemble-readme.sh            # validate cards and update README.md, ABOUT.md, docs/packages/README.md
#   ./scripts/assemble-readme.sh --check    # exit 0 if valid and up to date, 1 if invalid or stale
#   ./scripts/assemble-readme.sh --stdout   # print generated blocks to stdout
# shellcheck disable=SC2310,SC2312

set -euo pipefail
export LC_ALL=C

script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
repo_root="${TAP_CARDS_REPO_ROOT:-$(cd "${script_dir}/.." && pwd -P)}"
readonly POLICY_HELPER="${script_dir}/ci/verify-patch-policy.sh"
readonly FORMULA_DIR="${repo_root}/Formula"
readonly CASK_DIR="${repo_root}/Casks"
readonly TAXONOMY_FILE="${repo_root}/docs/catalog/taxonomy.json"
readonly PACKAGES_DIR="${repo_root}/docs/packages"
readonly README_FILE="${repo_root}/README.md"
readonly ABOUT_FILE="${repo_root}/ABOUT.md"
readonly PACKAGES_README_FILE="${PACKAGES_DIR}/README.md"

# shellcheck source=scripts/ci/common.sh
source "${script_dir}/ci/common.sh"

work_dir=""
# Invoked indirectly via `trap cleanup EXIT`.
# shellcheck disable=SC2329
cleanup()
{
  local rc=$?
  if [[ -n "${work_dir}" && -d "${work_dir}" ]]
  then
    rm -rf -- "${work_dir}" || true
  fi
  return "${rc}"
}
trap cleanup EXIT

die()
{
  printf 'assemble-readme: %s\n' "$*" >&2
  exit 1
}

usage()
{
  cat >&2 <<'EOF'
Usage: assemble-readme.sh [--check | --stdout]
       assemble-readme.sh --help
EOF
  exit 2
}

mode="write"
while [[ "$#" -gt 0 ]]
do
  case "$1" in
    --check)
      [[ "${mode}" == "write" ]] || usage
      mode="check"
      ;;
    --stdout)
      [[ "${mode}" == "write" ]] || usage
      mode="stdout"
      ;;
    -h | --help)
      cat <<'EOF'
Usage: assemble-readme.sh [--check | --stdout]
       assemble-readme.sh --help
EOF
      exit 0
      ;;
    *)
      usage
      ;;
  esac
  shift
done

[[ -f "${POLICY_HELPER}" ]] || die "Missing helper script: ${POLICY_HELPER}"
[[ -f "${TAXONOMY_FILE}" ]] || die "Missing taxonomy manifest: ${TAXONOMY_FILE}"
[[ -d "${PACKAGES_DIR}" ]] || die "Missing packages directory: ${PACKAGES_DIR}"
command -v jq >/dev/null 2>&1 || die "jq is required"

# Reject symlinks under docs/catalog/ and docs/packages/.
check_no_symlinks()
{
  local dir="$1"
  local found=""
  [[ -d "${dir}" ]] || return 0
  if [[ -L "${dir}" ]]
  then
    die "Symlink not allowed: ${dir}"
  fi
  found="$(find "${dir}" -type l 2>/dev/null || true)"
  if [[ -n "${found}" ]]
  then
    die "Symlink not allowed under ${dir}: ${found}"
  fi
}

check_no_symlinks "${repo_root}/docs/catalog"
check_no_symlinks "${PACKAGES_DIR}"

jq -e '
  .schema == "artagon-tap-taxonomy/v1"
  and (.domains | type == "array" and length > 0)
  and all(.domains[];
    (.layer | type == "number")
    and (.id | type == "string" and length > 0)
    and (.title | type == "string" and length > 0)
    and (.anchor | type == "string" and length > 0)
    and (.short_label | type == "string" and length > 0)
    and (.kind == "formula" or .kind == "cask")
    and (.role | type == "string" and length > 0)
    and (.about_summary | type == "string" and length > 0)
    and (.quick_start_comment | type == "string" and length > 0)
  )
' "${TAXONOMY_FILE}" >/dev/null || die "Invalid taxonomy schema in ${TAXONOMY_FILE}"

work_dir="$(mktemp -d "${TMPDIR:-/tmp}/assemble-readme.XXXXXX")"
cards_ndjson="${work_dir}/cards.ndjson"
cards_json="${work_dir}/cards.json"
: >"${cards_ndjson}"

parse_cards_to_ndjson()
{
  local root_prefix="${repo_root}/"
  if [[ "$#" -eq 0 ]]
  then
    return 0
  fi

  awk -v root_prefix="${root_prefix}" '
    function json_escape(s) {
      gsub(/\\/, "\\\\", s)
      gsub(/"/, "\\\"", s)
      gsub(/\t/, "\\t", s)
      return s
    }
    function trim(s) {
      sub(/^[[:space:]]+/, "", s)
      sub(/[[:space:]]+$/, "", s)
      return s
    }
    function fail(msg) {
      printf "assemble-readme: %s\n", msg > "/dev/stderr"
      failed = 1
      exit 1
    }
    function flush_card() {
      if (!have_file) {
        return
      }
      if (state < 3 || hardening == "") {
        fail(card_rel " missing summary paragraph in card body")
      }
      # Rewrite local AGENTS.md links for root-level README.md rendering.
      gsub(/\(AGENTS\.md/, "(docs/packages/" exp_name "/AGENTS.md", hardening)
      out = out ",\"expected_name\":\"" json_escape(exp_name) "\""
      out = out ",\"expected_kind\":\"" json_escape(exp_kind) "\""
      out = out ",\"card_path\":\"" json_escape(card_rel) "\""
      out = out ",\"hardening\":\"" json_escape(hardening) "\"}"
      print out
    }
    BEGIN {
      have_file = 0
      failed = 0
    }
    FNR == 1 {
      if (have_file) {
        flush_card()
      }
      have_file = 1
      if (index(FILENAME, root_prefix) == 1) {
        card_rel = substr(FILENAME, length(root_prefix) + 1)
      } else {
        card_rel = FILENAME
      }
      n_parts = split(card_rel, parts, "/")
      exp_name = parts[n_parts - 1]
      exp_kind = (parts[n_parts] == "cask-card.md" ? "cask" : "formula")
      state = 0
      hardening = ""
      out = "{"
      first = 1
      if ($0 != "---") {
        fail(card_rel ":1 must start with YAML frontmatter delimiter ---")
      }
      state = 1
      next
    }
    state == 1 {
      if ($0 == "---") {
        state = 2
        next
      }
      if ($0 ~ /^[[:space:]]*$/ || $0 ~ /^[[:space:]]*#/) {
        next
      }
      colon = index($0, ":")
      if (colon == 0) {
        fail(card_rel ":" FNR " malformed frontmatter line")
      }
      key = trim(substr($0, 1, colon - 1))
      val = trim(substr($0, colon + 1))
      if (key !~ /^[a-z][a-z0-9_]*$/) {
        fail(card_rel ":" FNR " invalid frontmatter key: " key)
      }
      if (!first) {
        out = out ","
      }
      first = 0
      if (key == "order" || key == "mcp_order" || key == "pkgshare_order") {
        if (val !~ /^[0-9]+$/) {
          fail(card_rel ":" FNR " " key " must be an integer")
        }
        out = out "\"" key "\":" val
      } else if (key == "quick_start") {
        if (val != "true" && val != "false") {
          fail(card_rel ":" FNR " quick_start must be true or false")
        }
        out = out "\"" key "\":" val
      } else if (length(val) >= 2 && substr(val, 1, 1) == "\"" && substr(val, length(val), 1) == "\"") {
        out = out "\"" key "\":" val
      } else {
        out = out "\"" key "\":\"" json_escape(val) "\""
      }
      next
    }
    state == 2 {
      if ($0 ~ /^[[:space:]]*$/) {
        next
      }
      if ($0 ~ /^# /) {
        state = 3
        next
      }
      fail(card_rel ":" FNR " expected H1 heading after frontmatter")
    }
    state == 3 {
      if ($0 ~ /^```/) {
        state = 4
        next
      }
      if ($0 ~ /^[[:space:]]*$/) {
        if (hardening != "") {
          state = 4
        }
        next
      }
      line = trim($0)
      if (hardening == "") {
        hardening = line
      } else {
        hardening = hardening " " line
      }
      next
    }
    END {
      if (failed) {
        exit 1
      }
      flush_card()
    }
  ' "$@"
}

# 1. Verify every Formula/*.rb has a formula card and every Casks/*.rb has a cask card.
formula_count=0
cask_count=0
declare -a card_files_to_parse=()
declare -a apm_formula_names=()

if [[ -d "${FORMULA_DIR}" ]]
then
  shopt -s nullglob
  formula_files=("${FORMULA_DIR}"/*.rb)
  shopt -u nullglob
  for rb_file in ${formula_files[@]+"${formula_files[@]}"}
  do
    [[ -f "${rb_file}" ]] || continue
    pkg_name="$(basename "${rb_file}" .rb)"
    ci::require_formula_name "${pkg_name}" "formula filename"
    card_rel="docs/packages/${pkg_name}/card.md"
    card_path="${repo_root}/${card_rel}"
    [[ -f "${card_path}" ]] || die "Formula/${pkg_name}.rb is missing package card ${card_rel}"
    [[ -s "${card_path}" ]] || die "Package card ${card_rel} is empty"
    card_files_to_parse+=("${card_path}")
    if grep -Fq 'pkgshare/"apm/' "${rb_file}"
    then
      apm_formula_names+=("${pkg_name}")
    fi
    formula_count=$((formula_count + 1))
  done
fi

if [[ -d "${CASK_DIR}" ]]
then
  shopt -s nullglob
  cask_files=("${CASK_DIR}"/*.rb)
  shopt -u nullglob
  for rb_file in ${cask_files[@]+"${cask_files[@]}"}
  do
    [[ -f "${rb_file}" ]] || continue
    pkg_name="$(basename "${rb_file}" .rb)"
    ci::require_formula_name "${pkg_name}" "cask filename"
    card_rel="docs/packages/${pkg_name}/cask-card.md"
    card_path="${repo_root}/${card_rel}"
    [[ -f "${card_path}" ]] || die "Casks/${pkg_name}.rb is missing package card ${card_rel}"
    [[ -s "${card_path}" ]] || die "Package card ${card_rel} is empty"
    card_files_to_parse+=("${card_path}")
    cask_count=$((cask_count + 1))
  done
fi

parse_cards_to_ndjson ${card_files_to_parse[@]+"${card_files_to_parse[@]}"} >"${cards_ndjson}"

# 2. Reject orphan cards under docs/packages/ that lack a matching Formula/*.rb or Casks/*.rb.
shopt -s nullglob
all_formula_cards=("${PACKAGES_DIR}"/*/card.md)
all_cask_cards=("${PACKAGES_DIR}"/*/cask-card.md)
shopt -u nullglob

for card_path in ${all_formula_cards[@]+"${all_formula_cards[@]}"}
do
  [[ -f "${card_path}" ]] || continue
  pkg_name="$(basename "$(dirname "${card_path}")")"
  if [[ ! -f "${FORMULA_DIR}/${pkg_name}.rb" ]]
  then
    die "Orphan formula card docs/packages/${pkg_name}/card.md has no Formula/${pkg_name}.rb"
  fi
done

for card_path in ${all_cask_cards[@]+"${all_cask_cards[@]}"}
do
  [[ -f "${card_path}" ]] || continue
  pkg_name="$(basename "$(dirname "${card_path}")")"
  if [[ ! -f "${CASK_DIR}/${pkg_name}.rb" ]]
  then
    die "Orphan cask card docs/packages/${pkg_name}/cask-card.md has no Casks/${pkg_name}.rb"
  fi
done

jq -s '.' "${cards_ndjson}" >"${cards_json}" || die "Failed to parse card JSON (check quoted strings in frontmatter)"

# 3. Validate card schema, taxonomy domain references, kind alignment, guide targets, and pkgshare/apm parity.
validation_errors="$(
  jq -r --slurpfile tax "${TAXONOMY_FILE}" '
    ($tax[0].domains | map({ (.id): . }) | add) as $doms
    | .[]
    | . as $c
    | [
        (if $c.name != $c.expected_name then "\($c.card_path): name (\($c.name)) does not match directory (\($c.expected_name))" else empty end),
        (if $c.kind != $c.expected_kind then "\($c.card_path): kind (\($c.kind)) does not match card type (\($c.expected_kind))" else empty end),
        (if ($doms[$c.domain] // null) == null then "\($c.card_path): unknown domain \($c.domain)" else empty end),
        (if ($doms[$c.domain] // null) != null and $doms[$c.domain].kind != $c.kind then "\($c.card_path): kind \($c.kind) does not match domain \($c.domain) kind \($doms[$c.domain].kind)" else empty end),
        (if ($c.sub_domain // "") == "" then "\($c.card_path): missing sub_domain" else empty end),
        (if ($c.order | type) != "number" then "\($c.card_path): missing numeric order" else empty end),
        (if ($c.upstream_label // "") == "" then "\($c.card_path): missing upstream_label" else empty end),
        (if ($c.upstream_url // "") == "" then "\($c.card_path): missing upstream_url" else empty end),
        (if ($c.license // "") == "" then "\($c.card_path): missing license" else empty end),
        (if ($c.binaries // "") == "" then "\($c.card_path): missing binaries" else empty end),
        (if (($c.mcp_transport // "") != "" or ($c.mcp_entrypoint // "") != "") and (($c.mcp_transport // "") == "" or ($c.mcp_entrypoint // "") == "" or ($c.mcp_notes // "") == "") then "\($c.card_path): incomplete mcp_* fields" else empty end),
        (if (($c.pkgshare_assets // "") != "" or ($c.pkgshare_activation // "") != "") and (($c.pkgshare_assets // "") == "" or ($c.pkgshare_activation // "") == "") then "\($c.card_path): incomplete pkgshare_* fields" else empty end)
      ]
    | .[]
  ' "${cards_json}"
)"
if [[ -n "${validation_errors}" ]]
then
  die "Card validation failed:
${validation_errors}"
fi

# Verify every declared guide exists and every existing AGENTS.md is referenced by its card(s).
while IFS=$'\t' read -r card_path guide_path
do
  [[ -n "${guide_path}" ]] || continue
  [[ -f "${repo_root}/${guide_path}" ]] || die "${card_path}: guide file not found: ${guide_path}"
done < <(jq -r '.[] | select((.guide // "") != "") | [.card_path, .guide] | @tsv' "${cards_json}")

linked_guides_file="${work_dir}/linked-guides.txt"
jq -r '.[] | select((.guide // "") != "") | .guide' "${cards_json}" >"${linked_guides_file}"
shopt -s nullglob
all_guides=("${PACKAGES_DIR}"/*/AGENTS.md)
shopt -u nullglob
for guide_file in ${all_guides[@]+"${all_guides[@]}"}
do
  [[ -f "${guide_file}" ]] || continue
  pkg_name="$(basename "$(dirname "${guide_file}")")"
  guide_rel="docs/packages/${pkg_name}/AGENTS.md"
  if ! grep -Fqx "${guide_rel}" "${linked_guides_file}"
  then
    die "Agent guide ${guide_rel} is not linked from any card in docs/packages/${pkg_name}/"
  fi
done

# Verify every Formula/*.rb declaring pkgshare/"apm/ declares matching pkgshare_assets in its card.
if [[ "${#apm_formula_names[@]}" -gt 0 ]]
then
  apm_names_file="${work_dir}/apm-formula-names.txt"
  printf '%s\n' "${apm_formula_names[@]}" >"${apm_names_file}"
  apm_errors="$(
    jq -r --rawfile apm_raw "${apm_names_file}" '
      ($apm_raw | split("\n") | map(select(length > 0))) as $names
      | (map(select(.kind == "formula") | { (.name): (.pkgshare_assets // "") }) | add // {}) as $assets
      | $names[]
      | . as $n
      | if (($assets[$n] // "") | contains("apm/\($n)/")) then empty
        else "Formula/\($n).rb declares pkgshare/\"apm/ but docs/packages/\($n)/card.md pkgshare_assets must reference apm/\($n)/"
        end
    ' "${cards_json}"
  )"
  if [[ -n "${apm_errors}" ]]
  then
    die "${apm_errors}"
  fi
fi

total_count=$((formula_count + cask_count))

# 4. Render all 7 deterministic blocks.
render_quick_start_bundles()
{
  printf '%s\n' "<!-- BEGIN TAP_QUICK_START_BUNDLES -->"
  printf '%s\n' "<!-- Auto-generated from docs/catalog/taxonomy.json and docs/packages/*/{card,cask-card}.md by scripts/assemble-readme.sh. Do not edit manually. -->"
  printf '%s\n' '```sh'
  jq -r --slurpfile cards "${cards_json}" '
    def chunk($n):
      if length == 0 then []
      else [.[0:$n]] + (.[$n:] | chunk($n))
      end;
    .domains
    | sort_by(.layer)
    | to_entries
    | map(
        .key as $idx
        | .value as $d
        | ([$cards[0][] | select(.domain == $d.id and ((.quick_start // true) == true))] | sort_by(.order, .name)) as $items
        | if ($items | length) == 0 then empty
          else
            ($items | map(select((.quick_start_note // "") == ""))) as $main_items
            | ($items | map(select((.quick_start_note // "") != ""))) as $noted_items
            | (if $d.kind == "cask" then "brew install --cask " else "brew install " end) as $prefix
            | (if $idx > 0 then "\n" else "" end)
            + "# \($d.quick_start_comment)\n"
            + (
                if ($main_items | length) > 0 then
                  ($main_items | map("artagon/aitools/\(.name)") | chunk(5)
                    | to_entries
                    | map(
                        (if .key == 0 then $prefix else "  " end)
                        + (.value | join(" "))
                        + (if .key < ((($main_items | length) - 1) / 5 | floor) then " \\" else "" end)
                      )
                    | join("\n")
                  )
                else ""
                end
              )
            + (
                if ($noted_items | length) > 0 then
                  "\n\n" + (
                    $noted_items
                    | map("# \(.quick_start_note)\n\($prefix)artagon/aitools/\(.name)")
                    | join("\n\n")
                  )
                else ""
                end
              )
          end
      )
    | join("\n")
  ' "${TAXONOMY_FILE}"
  printf '%s\n' '```'
  printf '%s\n' "<!-- END TAP_QUICK_START_BUNDLES -->"
}

render_domain_taxonomy()
{
  local domain_count=""
  domain_count="$(jq -r '.domains | length' "${TAXONOMY_FILE}")"
  printf '%s\n' "<!-- BEGIN TAP_DOMAIN_TAXONOMY -->"
  printf '%s\n' "<!-- Auto-generated from docs/catalog/taxonomy.json and docs/packages/*/{card,cask-card}.md by scripts/assemble-readme.sh. Do not edit manually. -->"
  printf '\n'
  printf 'The tap organizes **%d** tools (**%d** formulae + **%d** macOS casks) into **%d** capability domains.\n' \
    "${total_count}" "${formula_count}" "${cask_count}" "${domain_count}"
  printf '\n'
  printf '%s\n' '```mermaid'
  printf '%s\n' 'flowchart LR'
  jq -r --slurpfile cards "${cards_json}" '
    (.domains | sort_by(.layer) | map(
      . as $d
      | ([$cards[0][] | select(.domain == $d.id)] | length) as $cnt
      | { key: ($d.layer | tostring), value: "\($d.short_label) (\($cnt))" }
    ) | from_entries) as $labels
    | if ((.flowchart_edges // []) | length) > 0 then
        .flowchart_edges[]
        | "  D\(.[0])[\"\($labels[.[0]])\"] \(.[1]) D\(.[2])[\"\($labels[.[2]])\"]"
      else
        .domains | sort_by(.layer) | . as $ds
        | range(0; ($ds | length) - 1)
        | ($ds[.].layer | tostring) as $a
        | ($ds[. + 1].layer | tostring) as $b
        | "  D\($a)[\"\($labels[$a])\"] --> D\($b)[\"\($labels[$b])\"]"
      end
  ' "${TAXONOMY_FILE}"
  printf '%s\n' '```'
  printf '\n'
  printf '%s\n' '| Layer | Domain | Kind & Count | Primary Role |'
  printf '%s\n' '| :--- | :--- | :--- | :--- |'
  jq -r --slurpfile cards "${cards_json}" '
    .domains
    | sort_by(.layer)
    | .[]
    | . as $d
    | ([$cards[0][] | select(.domain == $d.id)] | length) as $cnt
    | (
        if $d.kind == "cask" then
          (if $cnt == 1 then "1 cask" else "\($cnt) casks" end)
        else
          (if $cnt == 1 then "1 formula" else "\($cnt) formulae" end)
        end
      ) as $kind_count
    | "| **\($d.layer)** | [\($d.title)](#\($d.anchor)) | \($kind_count) | \($d.role) |"
  ' "${TAXONOMY_FILE}"
  printf '%s\n' "<!-- END TAP_DOMAIN_TAXONOMY -->"
}

render_domain_catalog()
{
  local layer="" dom_id="" title="" kind="" before_inc="" after_inc=""
  printf '%s\n' "<!-- BEGIN TAP_DOMAIN_CATALOG -->"
  printf '%s\n' "<!-- Auto-generated from docs/catalog/taxonomy.json and docs/packages/*/{card,cask-card}.md by scripts/assemble-readme.sh. Do not edit manually. -->"

  while IFS=$'\t' read -r layer dom_id title kind before_inc after_inc
  do
    [[ -n "${dom_id}" ]] || continue
    printf '\n'
    printf '### %s. %s\n' "${layer}" "${title}"
    if [[ -n "${before_inc}" && "${before_inc}" != "-" ]]
    then
      [[ -f "${repo_root}/${before_inc}" ]] || die "Missing before_table_include: ${before_inc}"
      printf '\n'
      cat "${repo_root}/${before_inc}"
    fi
    printf '\n'
    if [[ "${kind}" == "cask" ]]
    then
      printf '%s\n' '| Cask | Sub-Domain | Upstream & License | App & CLI Assets | Tap Build & Hardening |'
    else
      printf '%s\n' '| Formula | Sub-Domain | Upstream & License | Binaries & Assets | Tap Build & Runtime Hardening |'
    fi
    printf '%s\n' '| :--- | :--- | :--- | :--- | :--- |'
    jq -r --arg dom "${dom_id}" '
      def format_license($lic):
        if ($lic | startswith(":cannot_represent — ")) then
          "(`:cannot_represent` — \($lic | ltrimstr(":cannot_represent — ")))"
        else
          "(`\($lic)`)"
        end;
      [.[] | select(.domain == $dom)]
      | sort_by(.order, .name)
      | .[]
      | (if .kind == "cask" then "Casks/\(.name).rb" else "Formula/\(.name).rb" end) as $rb
      | "| [`\(.name)`](\($rb)) · [card](\(.card_path)) | \(.sub_domain) | [\(.upstream_label)](\(.upstream_url)) \(format_license(.license)) | \(.binaries) | \(.hardening) |"
    ' "${cards_json}"
    if [[ -n "${after_inc}" && "${after_inc}" != "-" ]]
    then
      [[ -f "${repo_root}/${after_inc}" ]] || die "Missing after_table_include: ${after_inc}"
      printf '\n'
      cat "${repo_root}/${after_inc}"
    fi
  done < <(
    jq -r '
      .domains
      | sort_by(.layer)
      | .[]
      | [
          (.layer | tostring),
          .id,
          .title,
          .kind,
          (if (.before_table_include // "") == "" then "-" else .before_table_include end),
          (if (.after_table_include // "") == "" then "-" else .after_table_include end)
        ]
      | @tsv
    ' "${TAXONOMY_FILE}"
  )
  printf '%s\n' "<!-- END TAP_DOMAIN_CATALOG -->"
}

render_mcp_reference()
{
  printf '%s\n' "<!-- BEGIN TAP_MCP_REFERENCE -->"
  printf '%s\n' "<!-- Auto-generated from docs/packages/*/card.md by scripts/assemble-readme.sh. Do not edit manually. -->"
  printf '\n'
  printf '%s\n' '| Formula | Transport | Stable Entrypoint & Arguments | Required Env / Notes |'
  printf '%s\n' '| :--- | :--- | :--- | :--- |'
  jq -r '
    [.[] | select(.kind == "formula" and (.mcp_transport // "") != "")]
    | sort_by((.mcp_order // 999999), .name)
    | .[]
    | "| `\(.name)` | \(.mcp_transport) | \(.mcp_entrypoint) | \(.mcp_notes) |"
  ' "${cards_json}"
  printf '%s\n' "<!-- END TAP_MCP_REFERENCE -->"
}

render_pkgshare_skills()
{
  printf '%s\n' "<!-- BEGIN TAP_PKGSHARE_SKILLS -->"
  printf '%s\n' "<!-- Auto-generated from docs/packages/*/card.md by scripts/assemble-readme.sh. Do not edit manually. -->"
  printf '\n'
  printf '%s\n' '| Formula | Installed Asset Path | Opt-In Activation |'
  printf '%s\n' '| :--- | :--- | :--- |'
  jq -r '
    [.[] | select(.kind == "formula" and (.pkgshare_assets // "") != "")]
    | sort_by((.pkgshare_order // 999999), .name)
    | .[]
    | "| `\(.name)` | \(.pkgshare_assets) | \(.pkgshare_activation) |"
  ' "${cards_json}"
  printf '%s\n' "<!-- END TAP_PKGSHARE_SKILLS -->"
}

render_about_domains()
{
  printf '%s\n' "<!-- BEGIN ABOUT_CAPABILITY_DOMAINS -->"
  printf '%s\n' "<!-- Auto-generated from docs/catalog/taxonomy.json and docs/packages/*/{card,cask-card}.md by scripts/assemble-readme.sh. Do not edit manually. -->"
  printf '\n'
  jq -r --slurpfile cards "${cards_json}" '
    .domains
    | sort_by(.layer)
    | .[]
    | . as $d
    | ([$cards[0][] | select(.domain == $d.id)] | length) as $cnt
    | (
        if $d.kind == "cask" then
          (if $cnt == 1 then "`1` cask" else "`\($cnt)` casks" end)
        else
          (if $cnt == 1 then "`1` formula" else "`\($cnt)` formulae" end)
        end
      ) as $kind_count
    | "\($d.layer). **\($d.title)** (\($kind_count)) — \($d.about_summary)"
  ' "${TAXONOMY_FILE}"
  printf '%s\n' "<!-- END ABOUT_CAPABILITY_DOMAINS -->"
}

render_packages_index()
{
  printf '%s\n' "<!-- BEGIN PACKAGE_CARDS_AND_GUIDES -->"
  printf '%s\n' "<!-- Auto-generated from docs/catalog/taxonomy.json and docs/packages/*/{card,cask-card}.md by scripts/assemble-readme.sh. Do not edit manually. -->"
  printf '\n'
  printf '%s\n' '| Package | Kind | Domain | Sub-Domain | Card | Agent Guide |'
  printf '%s\n' '| :--- | :--- | :--- | :--- | :--- | :--- |'
  jq -r --slurpfile tax "${TAXONOMY_FILE}" '
    ($tax[0].domains | map({ (.id): . }) | add) as $doms
    | sort_by(.name, (if .kind == "formula" then 0 else 1 end))
    | .[]
    | ($doms[.domain]) as $d
    | (if .kind == "cask" then "Cask" else "Formula" end) as $kind_label
    | (if .kind == "cask" then "[`cask-card.md`](\(.name)/cask-card.md)" else "[`card.md`](\(.name)/card.md)" end) as $card_link
    | (if (.guide // "") != "" then "[`docs/packages/\(.name)/AGENTS.md`](\(.name)/AGENTS.md)" else "—" end) as $guide_link
    | "| `\(.name)` | \($kind_label) | \($d.layer) (\($d.short_label | sub("^[0-9]+\\. "; ""))) | \(.sub_domain) | \($card_link) | \($guide_link) |"
  ' "${cards_json}"
  printf '%s\n' "<!-- END PACKAGE_CARDS_AND_GUIDES -->"
}

if [[ "${mode}" == "stdout" ]]
then
  render_quick_start_bundles
  printf '\n'
  render_domain_taxonomy
  printf '\n'
  render_domain_catalog
  printf '\n'
  render_mcp_reference
  printf '\n'
  render_pkgshare_skills
  printf '\n'
  render_about_domains
  printf '\n'
  render_packages_index
  exit 0
fi

apply_or_check_file()
{
  local target_path="$1"
  local candidate_path="$2"
  local label="$3"
  local target_dir="" target_base="" tmp_dest=""

  if [[ "${mode}" == "check" ]]
  then
    if ! cmp -s "${target_path}" "${candidate_path}"
    then
      die "${label} (${target_path}) is out of date; run ./scripts/assemble-readme.sh"
    fi
    return 0
  fi

  if ! cmp -s "${target_path}" "${candidate_path}"
  then
    target_dir="$(cd "$(dirname "${target_path}")" && pwd -P)"
    target_base="$(basename "${target_path}")"
    tmp_dest="$(mktemp "${target_dir}/.${target_base}.tmp.XXXXXX")"
    cp -- "${candidate_path}" "${tmp_dest}"
    chmod 0644 "${tmp_dest}"
    mv -f -- "${tmp_dest}" "${target_path}"
  fi
}

[[ -f "${README_FILE}" ]] || die "README not found: ${README_FILE}"
[[ -f "${ABOUT_FILE}" ]] || die "ABOUT not found: ${ABOUT_FILE}"
[[ -f "${PACKAGES_README_FILE}" ]] || die "docs/packages/README.md not found: ${PACKAGES_README_FILE}"

qs_block="${work_dir}/quick-start.md"
tax_block="${work_dir}/taxonomy.md"
cat_block="${work_dir}/catalog.md"
mcp_block="${work_dir}/mcp.md"
pkg_block="${work_dir}/pkgshare.md"
about_dom_block="${work_dir}/about-domains.md"
pkg_idx_block="${work_dir}/packages-index.md"

render_quick_start_bundles >"${qs_block}"
render_domain_taxonomy >"${tax_block}"
render_domain_catalog >"${cat_block}"
render_mcp_reference >"${mcp_block}"
render_pkgshare_skills >"${pkg_block}"
render_about_domains >"${about_dom_block}"
render_packages_index >"${pkg_idx_block}"

r_step1="${work_dir}/readme-1.md"
r_step2="${work_dir}/readme-2.md"
r_step3="${work_dir}/readme-3.md"
r_step4="${work_dir}/readme-4.md"
r_step5="${work_dir}/readme-5.md"

"${BASH}" "${POLICY_HELPER}" replace-block "${README_FILE}" "${r_step1}" "${qs_block}" "TAP_QUICK_START_BUNDLES" ||
  die "Failed to update TAP_QUICK_START_BUNDLES in ${README_FILE}"
"${BASH}" "${POLICY_HELPER}" replace-block "${r_step1}" "${r_step2}" "${tax_block}" "TAP_DOMAIN_TAXONOMY" ||
  die "Failed to update TAP_DOMAIN_TAXONOMY in ${README_FILE}"
"${BASH}" "${POLICY_HELPER}" replace-block "${r_step2}" "${r_step3}" "${cat_block}" "TAP_DOMAIN_CATALOG" ||
  die "Failed to update TAP_DOMAIN_CATALOG in ${README_FILE}"
"${BASH}" "${POLICY_HELPER}" replace-block "${r_step3}" "${r_step4}" "${mcp_block}" "TAP_MCP_REFERENCE" ||
  die "Failed to update TAP_MCP_REFERENCE in ${README_FILE}"
"${BASH}" "${POLICY_HELPER}" replace-block "${r_step4}" "${r_step5}" "${pkg_block}" "TAP_PKGSHARE_SKILLS" ||
  die "Failed to update TAP_PKGSHARE_SKILLS in ${README_FILE}"

about_out="${work_dir}/about-out.md"
"${BASH}" "${POLICY_HELPER}" replace-block "${ABOUT_FILE}" "${about_out}" "${about_dom_block}" "ABOUT_CAPABILITY_DOMAINS" ||
  die "Failed to update ABOUT_CAPABILITY_DOMAINS in ${ABOUT_FILE}"

pkg_readme_out="${work_dir}/packages-readme-out.md"
"${BASH}" "${POLICY_HELPER}" replace-block "${PACKAGES_README_FILE}" "${pkg_readme_out}" "${pkg_idx_block}" "PACKAGE_CARDS_AND_GUIDES" ||
  die "Failed to update PACKAGE_CARDS_AND_GUIDES in ${PACKAGES_README_FILE}"

apply_or_check_file "${README_FILE}" "${r_step5}" "README card-assembled sections"
apply_or_check_file "${ABOUT_FILE}" "${about_out}" "ABOUT capability domains"
apply_or_check_file "${PACKAGES_README_FILE}" "${pkg_readme_out}" "docs/packages/README.md card index"
