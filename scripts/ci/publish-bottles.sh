#!/usr/bin/env bash
# Stage, validate, publish, and verify bottle pull requests for `.github/workflows/publish.yml`.
#
# Target contract: Bash 3.2+ executable; Linux GNU + macOS BSD userland; requires awk, brew, cmp, git, gh, jq, unzip.
# Security boundary:
# - Workflow steps copy `scripts/` from `refs/heads/main` into `${RUNNER_TEMP}/trusted-scripts`
#   before applying any PR commits (`brew pr-pull` or `git am`), and invoke this script from
#   that trusted copy so PR diffs cannot alter running CI code.
# shellcheck disable=SC2310,SC2312

set -euo pipefail
export LC_ALL=C

CI_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
SCRIPTS_DIR="$(cd "${CI_DIR}/.." && pwd -P)"
# shellcheck source=scripts/ci/common.sh
source "${CI_DIR}/common.sh"

list_releases_json()
{
  local repo_slug="$1"
  gh api --paginate "repos/${repo_slug}/releases?per_page=100" | jq -s 'add // []'
}

check_protected_paths()
{
  local base_sha="$1"
  local head_sha="$2"
  local allow_wf="$3"
  if [[ "${allow_wf}" == "true" ]]
  then
    return 0
  fi
  local diff_out="${RUNNER_TEMP}/protected-paths.txt"
  git diff --name-only --no-renames "${base_sha}" "${head_sha}" -- '.github/' 'scripts/' >"${diff_out}"
  if [[ -s "${diff_out}" ]]
  then
    ci::fail "Pull request modifies protected .github/ or scripts/ paths; pass allow_workflow_changes=true only after auditing diffs"
  fi
}

is_open_target_pr()
{
  local pr_json="$1"
  local expected_head="$2"
  [[ "$(printf '%s\n' "${pr_json}" | jq -r .state)" == "OPEN" ]] &&
    [[ "$(printf '%s\n' "${pr_json}" | jq -r .isCrossRepository)" == "false" ]] &&
    [[ "$(printf '%s\n' "${pr_json}" | jq -r .baseRefName)" == "main" ]] &&
    [[ "$(printf '%s\n' "${pr_json}" | jq -r .headRefOid)" == "${expected_head}" ]]
}

subcmd="${1:-}"
[[ -n "${subcmd}" ]] || ci::fail "Usage: publish-bottles.sh <subcommand>"

case "${subcmd}" in
  validate)
    ci::require_main_ref
    ci::require_repo_slug "${GITHUB_REPOSITORY:-}"
    [[ -n "${RUNNER_TEMP:-}" && -d "${RUNNER_TEMP}" ]] || ci::fail "RUNNER_TEMP is not a directory"
    [[ -n "${GITHUB_OUTPUT:-}" ]] || ci::fail "GITHUB_OUTPUT is unset"
    ci::require_uint "${PULL_REQUEST:-}" "pull_request"
    ci::require_sha40 "${HEAD_SHA:-}" "head_sha"

    allow_missing="${ALLOW_MISSING_MANIFEST:-false}"
    allow_workflows="${ALLOW_WORKFLOW_CHANGES:-false}"
    ci::require_bool "${allow_missing}" "allow_missing_manifest"
    ci::require_bool "${allow_workflows}" "allow_workflow_changes"

    pr="$(gh pr view "${PULL_REQUEST}" --repo "${GITHUB_REPOSITORY}" \
      --json state,isCrossRepository,baseRefName,headRefOid)"
    [[ "$(printf '%s\n' "${pr}" | jq -r .state)" == "OPEN" ]] ||
      ci::fail "Pull request #${PULL_REQUEST} is not open"
    [[ "$(printf '%s\n' "${pr}" | jq -r .isCrossRepository)" == "false" ]] ||
      ci::fail "Refusing to publish bottles built from a fork"
    [[ "$(printf '%s\n' "${pr}" | jq -r .baseRefName)" == "main" ]] ||
      ci::fail "The pull request must target main"
    [[ "$(printf '%s\n' "${pr}" | jq -r .headRefOid)" == "${HEAD_SHA}" ]] ||
      ci::fail "The pull request head is not ${HEAD_SHA}"

    cmp_json="$(gh api "repos/${GITHUB_REPOSITORY}/compare/main...${HEAD_SHA}")"
    behind="$(printf '%s\n' "${cmp_json}" | jq -r .behind_by)"
    [[ "${behind}" == "0" ]] ||
      ci::fail "The pull request is ${behind} commits behind main; update it and rerun tests"

    base_main_sha="$(git rev-parse HEAD)"
    ci::require_sha40 "${base_main_sha}" "base_main_sha"
    git fetch --no-tags origin "${HEAD_SHA}"
    git merge-base --is-ancestor "${base_main_sha}" "${HEAD_SHA}" ||
      ci::fail "The pull request head ${HEAD_SHA} does not descend from main (${base_main_sha}); update it and rerun tests"

    check_protected_paths "${base_main_sha}" "${HEAD_SHA}" "${allow_workflows}"

    run_obj="$(
      gh api "repos/${GITHUB_REPOSITORY}/actions/workflows/tests.yml/runs?head_sha=${HEAD_SHA}&per_page=100" |
        jq -c --arg repo "${GITHUB_REPOSITORY}" '
          [.workflow_runs[]
            | select(.head_repository.full_name == $repo and (.event == "pull_request" or .event == "workflow_dispatch"))
          ] as $runs
          | ([$runs[] | select(.conclusion != "action_required" and .conclusion != "skipped")] | if length > 0 then . else $runs end)
          | sort_by(.created_at, .id)
          | last // empty
        '
    )"
    [[ -n "${run_obj}" ]] || ci::fail "No tests.yml run found for ${HEAD_SHA}"
    conclusion="$(printf '%s\n' "${run_obj}" | jq -r '.conclusion // "missing"')"
    [[ "${conclusion}" == "success" ]] ||
      ci::fail "Newest tests.yml run for ${HEAD_SHA} is ${conclusion}, not success"

    test_run_id="$(printf '%s\n' "${run_obj}" | jq -r '.id | tostring')"
    test_run_attempt="$(printf '%s\n' "${run_obj}" | jq -r '.run_attempt | tostring')"
    ci::require_uint "${test_run_id}" "test_run_id"
    ci::require_uint "${test_run_attempt}" "test_run_attempt"
    printf 'test_run_id=%s\n' "${test_run_id}" >>"${GITHUB_OUTPUT}"

    raw_oses="$(
      set -e
      ci::matrix_oses
    )"
    read -r -a matrix_oses <<<"${raw_oses}"
    [[ "${#matrix_oses[@]}" -gt 0 ]] || ci::fail "CI_MATRIX_OSES must not be empty"

    arts_json="$(gh api "repos/${GITHUB_REPOSITORY}/actions/runs/${test_run_id}/artifacts?per_page=100")"
    rm -rf -- "${RUNNER_TEMP}/verified-bottles" "${RUNNER_TEMP}/verified-provenance"
    mkdir -p -- "${RUNNER_TEMP}/verified-bottles" "${RUNNER_TEMP}/verified-provenance/sboms"

    manifest_files=()
    for matrix_os in ${matrix_oses[@]+"${matrix_oses[@]}"}
    do
      ci::require_matrix_os "${matrix_os}" "matrix_os"
      bottles_art_name="bottles_${matrix_os}"
      bottles_art="$(
        printf '%s\n' "${arts_json}" |
          jq -c --arg n "${bottles_art_name}" '[.artifacts[] | select(.name == $n and .expired == false)] | first // empty'
      )"
      if [[ -z "${bottles_art}" ]]
      then
        if [[ "${matrix_os}" == "macos-26" ]]
        then
          ci::fail "Run ${test_run_id} has no active ${bottles_art_name} artifact (dispatch tests.yml with -f include_macos=true or apply the 'build-macos-bottles' PR label first)"
        fi
        ci::fail "Run ${test_run_id} has no active ${bottles_art_name} artifact"
      fi

      bottles_id="$(printf '%s\n' "${bottles_art}" | jq -r '.id | tostring')"
      ci::require_uint "${bottles_id}" "${bottles_art_name} artifact id"
      bottles_digest="$(printf '%s\n' "${bottles_art}" | jq -r '.digest // empty')"
      [[ "${bottles_digest}" =~ ^sha256:[0-9a-f]{64}$ ]] ||
        ci::fail "${bottles_art_name} missing sha256 digest"

      bottles_zip="${RUNNER_TEMP}/bottles-${matrix_os}.zip"
      gh api "repos/${GITHUB_REPOSITORY}/actions/artifacts/${bottles_id}/zip" >"${bottles_zip}"
      actual_zip_digest="sha256:$(
        set -e
        ci::sha256_hex "${bottles_zip}"
      )"
      [[ "${actual_zip_digest}" == "${bottles_digest}" ]] ||
        ci::fail "${bottles_art_name} ZIP digest mismatch"
      unzip -n -q "${bottles_zip}" -d "${RUNNER_TEMP}/verified-bottles"

      prov_art_name="provenance_${matrix_os}"
      prov_art="$(
        printf '%s\n' "${arts_json}" |
          jq -c --arg n "${prov_art_name}" '[.artifacts[] | select(.name == $n and .expired == false)] | first // empty'
      )"
      if [[ -n "${prov_art}" ]]
      then
        prov_id="$(printf '%s\n' "${prov_art}" | jq -r '.id | tostring')"
        ci::require_uint "${prov_id}" "${prov_art_name} artifact id"
        prov_digest="$(printf '%s\n' "${prov_art}" | jq -r '.digest // empty')"
        [[ "${prov_digest}" =~ ^sha256:[0-9a-f]{64}$ ]] ||
          ci::fail "${prov_art_name} missing sha256 digest"
        prov_zip="${RUNNER_TEMP}/provenance-${matrix_os}.zip"
        prov_os_dir="${RUNNER_TEMP}/verified-provenance/${matrix_os}"
        mkdir -p -- "${prov_os_dir}"
        gh api "repos/${GITHUB_REPOSITORY}/actions/artifacts/${prov_id}/zip" >"${prov_zip}"
        actual_zip_digest="sha256:$(
          set -e
          ci::sha256_hex "${prov_zip}"
        )"
        [[ "${actual_zip_digest}" == "${prov_digest}" ]] ||
          ci::fail "${prov_art_name} ZIP digest mismatch"
        unzip -n -q "${prov_zip}" -d "${prov_os_dir}"

        manifest_path="${prov_os_dir}/build-manifest.json"
        [[ -f "${manifest_path}" ]] ||
          ci::fail "Missing build-manifest.json in ${prov_art_name}"
        jq -e \
          --arg head "${HEAD_SHA}" \
          --arg run_id "${test_run_id}" \
          --arg attempt "${test_run_attempt}" \
          --arg mos "${matrix_os}" \
          '.schema == "artagon-bottle-build-manifest/v1" and .head_sha == $head and .run_id == $run_id and ((.run_attempt | tonumber) >= 1 and (.run_attempt | tonumber) <= ($attempt | tonumber)) and .matrix_os == $mos' \
          "${manifest_path}" >/dev/null ||
          ci::fail "${prov_art_name} build-manifest.json failed head_sha/run_id/run_attempt/matrix_os check"
        manifest_files+=("${manifest_path}")

        shopt -s nullglob
        sbom_files=("${prov_os_dir}"/*.spdx.json "${prov_os_dir}"/*.cdx.json)
        shopt -u nullglob
        for sbom_file in ${sbom_files[@]+"${sbom_files[@]}"}
        do
          sbom_base="$(basename "${sbom_file}")"
          ci::require_safe_filename "${sbom_base}" "SBOM filename"
          [[ ! -e "${RUNNER_TEMP}/verified-provenance/sboms/${sbom_base}" ]] ||
            ci::fail "Duplicate SBOM filename across provenance artifacts: ${sbom_base}"
          cp -- "${sbom_file}" "${RUNNER_TEMP}/verified-provenance/sboms/${sbom_base}"
        done
      elif [[ "${allow_missing}" != "true" ]]
      then
        ci::fail "Run ${test_run_id} has no active ${prov_art_name} artifact (set allow_missing_manifest=true only for pre-provenance PRs)"
      fi
    done

    if [[ "${#manifest_files[@]}" -gt 0 ]]
    then
      if [[ "${#manifest_files[@]}" -ne "${#matrix_oses[@]}" && "${allow_missing}" != "true" ]]
      then
        ci::fail "Incomplete provenance_* artifacts on run ${test_run_id}"
      fi
      jq -s '[.[].bottles[]]' "${manifest_files[@]}" \
        >"${RUNNER_TEMP}/verified-provenance/combined-bottles.json"
    fi
    ;;

  stage)
    ci::require_main_ref
    ci::require_repo_slug "${GITHUB_REPOSITORY:-}"
    [[ -n "${RUNNER_TEMP:-}" && -d "${RUNNER_TEMP}" ]] || ci::fail "RUNNER_TEMP is not a directory"
    [[ -n "${GITHUB_OUTPUT:-}" ]] || ci::fail "GITHUB_OUTPUT is unset"
    ci::require_uint "${PULL_REQUEST:-}" "pull_request"
    ci::require_sha40 "${HEAD_SHA:-}" "head_sha"
    ci::require_uint "${TEST_RUN_ID:-}" "test_run_id"

    raw_oses="$(
      set -e
      ci::matrix_oses
    )"
    read -r -a matrix_oses <<<"${raw_oses}"
    [[ "${#matrix_oses[@]}" -gt 0 ]] || ci::fail "CI_MATRIX_OSES must not be empty"
    expected_tags=()
    for matrix_os in ${matrix_oses[@]+"${matrix_oses[@]}"}
    do
      ci::require_matrix_os "${matrix_os}" "matrix_os"
      expected_tag="$(
        set -e
        ci::matrix_os_bottle_tag "${matrix_os}"
      )"
      expected_tags+=("${expected_tag}")
    done

    export USER="${USER:-$(id -un)}"
    base_main_sha="$(git rev-parse HEAD)"
    ci::require_sha40 "${base_main_sha}" "base_main_sha"
    printf 'base_main_sha=%s\n' "${base_main_sha}" >>"${GITHUB_OUTPUT}"

    brew pr-pull --debug --no-upload \
      --workflows=publish.yml --ignore-missing-artifacts=publish.yml \
      --tap="${GITHUB_REPOSITORY}" --head-sha="${HEAD_SHA}" \
      "${PULL_REQUEST}"

    sorted_json_list="${RUNNER_TEMP}/sorted-bottle-jsons.txt"
    (
      cd "${RUNNER_TEMP}/verified-bottles"
      shopt -s nullglob
      raw_json_files=(./*.bottle.json)
      shopt -u nullglob
      [[ "${#raw_json_files[@]}" -gt 0 ]] || ci::fail "No *.bottle.json files in verified bottles_* artifacts"

      rank_tsv="${RUNNER_TEMP}/bottle-json-ranks.tsv"
      : >"${rank_tsv}"
      for jf in "${raw_json_files[@]}"
      do
        jf_base="$(basename "${jf}")"
        ci::require_safe_filename "${jf_base}" "bottle JSON filename"
        jf_formula="$(jq -r 'to_entries[0].value.formula.name' "${jf}")"
        jf_tag="$(jq -r 'to_entries[0].value.bottle.tags | keys[0]' "${jf}")"
        ci::require_formula_name "${jf_formula}" "formula.name"
        ci::require_bottle_tag "${jf_tag}" "bottle.tag"
        jf_rank="$(
          set -e
          ci::bottle_tag_sort_rank "${jf_tag}"
        )"
        printf '%s\t%s\t%s\t%s\n' "${jf_formula}" "${jf_rank}" "${jf_tag}" "${jf_base}" >>"${rank_tsv}"
      done
      sort -t $'\t' -k1,1 -k2,2n -k3,3 "${rank_tsv}" | awk -F '\t' '{ print "./" $4 }' >"${sorted_json_list}"

      ordered_json_files=()
      while IFS= read -r ordered_jf
      do
        [[ -n "${ordered_jf}" ]] && ordered_json_files+=("${ordered_jf}")
      done <"${sorted_json_list}"
      [[ "${#ordered_json_files[@]}" -gt 0 ]] || ci::fail "Ordered bottle JSON list is empty"

      brew bottle --merge --write --no-all-checks "${ordered_json_files[@]}"
    )

    stage_dir="${RUNNER_TEMP}/publish-stage"
    rm -rf -- "${stage_dir}"
    mkdir -p -- "${stage_dir}/files"
    entries_jsonl="${RUNNER_TEMP}/map-entries.jsonl"
    : >"${entries_jsonl}"
    expected_formula_paths=()
    audited_formulae=" "

    json_files=()
    while IFS= read -r rel_jf
    do
      [[ -n "${rel_jf}" ]] && json_files+=("${RUNNER_TEMP}/verified-bottles/${rel_jf#./}")
    done <"${sorted_json_list}"

    for json_file in ${json_files[@]+"${json_files[@]}"}
    do
      formula_name="$(jq -r 'to_entries[0].value.formula.name' "${json_file}")"
      pkg_version="$(jq -r 'to_entries[0].value.formula.pkg_version' "${json_file}")"
      root_url="$(jq -r 'to_entries[0].value.bottle.root_url' "${json_file}")"
      rebuild="$(jq -r 'to_entries[0].value.bottle.rebuild' "${json_file}")"

      ci::require_formula_name "${formula_name}" "formula.name"
      ci::require_uint "${rebuild}" "bottle.rebuild"

      release_tag="${formula_name}-${pkg_version}"
      expected_root_url="https://github.com/${GITHUB_REPOSITORY}/releases/download/${release_tag}"
      [[ "${root_url}" == "${expected_root_url}" ]] ||
        ci::fail "Unexpected root_url ${root_url} (expected ${expected_root_url})"

      if [[ "${audited_formulae}" != *" ${formula_name} "* ]]
      then
        audited_formulae="${audited_formulae}${formula_name} "
        expected_formula_paths+=("Formula/${formula_name}.rb")
        brew audit --skip-style "artagon/aitools/${formula_name}"
      fi

      while IFS=$'\t' read -r tag rel_fn brew_fn expected_sha
      do
        ci::require_bottle_tag "${tag}" "tag"
        ci::require_safe_filename "${rel_fn}" "release_filename"
        ci::require_safe_filename "${brew_fn}" "brew_filename"
        ci::require_sha256 "${expected_sha}" "expected_sha"

        bottle_file="${RUNNER_TEMP}/verified-bottles/${brew_fn}"
        [[ -f "${bottle_file}" ]] || ci::fail "Missing bottle file ${bottle_file}"
        actual_sha="$(
          set -e
          ci::sha256_hex "${bottle_file}"
        )"
        [[ "${actual_sha}" == "${expected_sha}" ]] ||
          ci::fail "Bottle digest mismatch on ${brew_fn}: expected ${expected_sha}, got ${actual_sha}"

        grep -Fq "${expected_sha}" "Formula/${formula_name}.rb" ||
          ci::fail "Formula/${formula_name}.rb does not contain merged bottle sha256 ${expected_sha}"

        spdx_src="${RUNNER_TEMP}/verified-provenance/sboms/${rel_fn}.spdx.json"
        cdx_src="${RUNNER_TEMP}/verified-provenance/sboms/${rel_fn}.cdx.json"
        if [[ -f "${RUNNER_TEMP}/verified-provenance/combined-bottles.json" ]]
        then
          [[ -f "${spdx_src}" && -f "${cdx_src}" ]] ||
            ci::fail "Missing SBOM files for ${rel_fn} in provenance_* artifacts"
          spdx_sha="$(
            set -e
            ci::sha256_hex "${spdx_src}"
          )"
          cdx_sha="$(
            set -e
            ci::sha256_hex "${cdx_src}"
          )"
          jq -e \
            --arg formula "${formula_name}" \
            --arg tag "${tag}" \
            --arg brew_fn "${brew_fn}" \
            --arg rel_fn "${rel_fn}" \
            --arg bottle_sha "${actual_sha}" \
            --arg spdx_sha "${spdx_sha}" \
            --arg cdx_sha "${cdx_sha}" \
            'any(.[];
              .formula == $formula
              and .tag == $tag
              and .brew_filename == $brew_fn
              and .release_filename == $rel_fn
              and .bottle_sha256 == $bottle_sha
              and .spdx_sha256 == $spdx_sha
              and .cdx_sha256 == $cdx_sha
            )' "${RUNNER_TEMP}/verified-provenance/combined-bottles.json" >/dev/null ||
            ci::fail "build-manifest.json cross-check failed for ${rel_fn}"
        else
          spdx_src="${RUNNER_TEMP}/generated-${rel_fn}.spdx.json"
          cdx_src="${RUNNER_TEMP}/generated-${rel_fn}.cdx.json"
          syft scan "file:${bottle_file}" \
            --source-name "${formula_name}" \
            --source-version "${pkg_version}" \
            --select-catalogers "+javascript-package-cataloger" \
            -o "spdx-json=${spdx_src}" \
            -o "cyclonedx-json=${cdx_src}"
          spdx_sha="$(
            set -e
            ci::sha256_hex "${spdx_src}"
          )"
          cdx_sha="$(
            set -e
            ci::sha256_hex "${cdx_src}"
          )"
        fi

        cp -- "${bottle_file}" "${stage_dir}/files/${rel_fn}"
        cp -- "${spdx_src}" "${stage_dir}/files/${rel_fn}.spdx.json"
        cp -- "${cdx_src}" "${stage_dir}/files/${rel_fn}.cdx.json"

        jq -c -n \
          --arg formula "${formula_name}" \
          --arg pkg_version "${pkg_version}" \
          --arg release_tag "${release_tag}" \
          --arg root_url "${root_url}" \
          --argjson rebuild "${rebuild}" \
          --arg tag "${tag}" \
          --arg brew_filename "${brew_fn}" \
          --arg release_filename "${rel_fn}" \
          --arg bottle_sha256 "${actual_sha}" \
          --arg spdx_sha256 "${spdx_sha}" \
          --arg cdx_sha256 "${cdx_sha}" \
          '{
            formula: $formula,
            pkg_version: $pkg_version,
            release_tag: $release_tag,
            root_url: $root_url,
            rebuild: $rebuild,
            tag: $tag,
            brew_filename: $brew_filename,
            release_filename: $release_filename,
            bottle_sha256: $bottle_sha256,
            spdx_sha256: $spdx_sha256,
            cdx_sha256: $cdx_sha256
          }' >>"${entries_jsonl}"
      done < <(
        jq -r '
          to_entries[0].value.bottle.tags
          | to_entries[]
          | [.key, .value.filename, .value.local_filename, .value.sha256]
          | @tsv
        ' "${json_file}"
      )
    done

    git fetch --no-tags origin "${HEAD_SHA}"

    pr_formulae_file="${RUNNER_TEMP}/pr-formulae.txt"
    git diff --name-only --no-renames --diff-filter=ACMR "${base_main_sha}" "${HEAD_SHA}" -- 'Formula/*.rb' >"${pr_formulae_file}"
    while IFS= read -r pr_formula_path
    do
      [[ -z "${pr_formula_path}" ]] && continue
      pr_formula_name="$(basename "${pr_formula_path}" .rb)"
      covered=0
      for bottled in "${expected_formula_paths[@]}"
      do
        if [[ "${pr_formula_path}" == "${bottled}" ]]
        then
          covered=1
          break
        fi
      done
      [[ "${covered}" -eq 1 ]] ||
        ci::fail "Changed formula ${pr_formula_path} is not covered by bottles_* from run ${TEST_RUN_ID}"

      for req_tag in "${expected_tags[@]}"
      do
        jq -s -e --arg f "${pr_formula_name}" --arg t "${req_tag}" \
          'any(.[]; .formula == $f and .tag == $t)' "${entries_jsonl}" >/dev/null ||
          ci::fail "Changed formula ${pr_formula_path} is missing required ${req_tag} bottle from run ${TEST_RUN_ID}"
      done
    done <"${pr_formulae_file}"

    repo_cwd="$(pwd -P)"
    doc_candidates=()
    if [[ -f README.md ]] && grep -Fq "<!-- BEGIN BOTTLE_PROVENANCE_TABLE -->" README.md
    then
      PROVENANCE_REPO_ROOT="${repo_cwd}" README_BOTTLES_FILE="${repo_cwd}/README.md" \
        bash "${SCRIPTS_DIR}/update-readme-bottles.sh"
      doc_candidates+=(README.md)
    fi
    if [[ -f README.md ]] && grep -Fq "<!-- BEGIN TAP_INVENTORY -->" README.md
    then
      TAP_DOCS_REPO_ROOT="${repo_cwd}" TAP_DOCS_README_FILE="${repo_cwd}/README.md" \
        bash "${SCRIPTS_DIR}/update-tap-docs.sh" --readme-only
      doc_candidates+=(README.md)
    fi
    if [[ -f ABOUT.md ]] && grep -Fq "<!-- BEGIN ABOUT_INVENTORY -->" ABOUT.md
    then
      TAP_DOCS_REPO_ROOT="${repo_cwd}" TAP_DOCS_ABOUT_FILE="${repo_cwd}/ABOUT.md" \
        bash "${SCRIPTS_DIR}/update-tap-docs.sh" --about-only
      doc_candidates+=(ABOUT.md)
    fi
    if [[ "${#doc_candidates[@]}" -gt 0 ]]
    then
      changed_docs=()
      for doc_path in README.md ABOUT.md
      do
        if [[ -f "${doc_path}" ]] && ! git diff --quiet -- "${doc_path}"
        then
          changed_docs+=("${doc_path}")
        fi
      done
      if [[ "${#changed_docs[@]}" -gt 0 ]]
      then
        git add -- "${changed_docs[@]}"
        git commit --message "docs: refresh tap inventory and bottle provenance"
      fi
    fi

    staged_diff_file="${RUNNER_TEMP}/staged-diff.txt"
    git diff --name-only --no-renames "${HEAD_SHA}" HEAD >"${staged_diff_file}"
    while IFS= read -r changed_path
    do
      [[ -z "${changed_path}" ]] && continue
      if [[ "${changed_path}" == "README.md" || "${changed_path}" == "ABOUT.md" ]]
      then
        continue
      fi
      matched=0
      for allowed in "${expected_formula_paths[@]}"
      do
        if [[ "${changed_path}" == "${allowed}" ]]
        then
          matched=1
          break
        fi
      done
      [[ "${matched}" -eq 1 ]] || ci::fail "Unexpected tree difference outside bottled formulae: ${changed_path}"
    done <"${staged_diff_file}"

    git format-patch --stdout "${base_main_sha}..HEAD" >"${stage_dir}/commits.mbox"
    [[ -s "${stage_dir}/commits.mbox" ]] || ci::fail "commits.mbox is empty"
    mbox_sha="$(
      set -e
      ci::sha256_hex "${stage_dir}/commits.mbox"
    )"
    printf 'commits_mbox_sha256=%s\n' "${mbox_sha}" >>"${GITHUB_OUTPUT}"

    jq -s '{
      schema: "artagon-bottle-release-map/v1",
      bottles: .
    }' "${entries_jsonl}" >"${stage_dir}/release-map.json"

    map_sha="$(
      set -e
      ci::sha256_hex "${stage_dir}/release-map.json"
    )"
    printf 'release_map_sha256=%s\n' "${map_sha}" >>"${GITHUB_OUTPUT}"
    ;;

  verify-patch-policy)
    ci::require_main_ref
    [[ -n "${RUNNER_TEMP:-}" && -d "${RUNNER_TEMP}" ]] || ci::fail "RUNNER_TEMP is not a directory"
    ci::require_sha40 "${BASE_MAIN_SHA:-}" "BASE_MAIN_SHA"
    ci::require_sha40 "${HEAD_SHA:-}" "HEAD_SHA"
    ci::require_sha256 "${RELEASE_MAP_SHA256:-}" "RELEASE_MAP_SHA256"
    ci::require_sha256 "${COMMITS_MBOX_SHA256:-}" "COMMITS_MBOX_SHA256"
    allow_workflows="${ALLOW_WORKFLOW_CHANGES:-false}"
    ci::require_bool "${allow_workflows}" "ALLOW_WORKFLOW_CHANGES"

    current_sha="$(git rev-parse HEAD)"
    [[ "${current_sha}" == "${BASE_MAIN_SHA}" ]] ||
      ci::fail "main moved from ${BASE_MAIN_SHA} to ${current_sha} during signing; aborting without rebasing"

    stage_dir="${RUNNER_TEMP}/publish-stage"
    actual_map_sha="$(
      set -e
      ci::sha256_hex "${stage_dir}/release-map.json"
    )"
    [[ "${actual_map_sha}" == "${RELEASE_MAP_SHA256}" ]] ||
      ci::fail "release-map.json digest mismatch in push-main"

    actual_mbox_sha="$(
      set -e
      ci::sha256_hex "${stage_dir}/commits.mbox"
    )"
    [[ "${actual_mbox_sha}" == "${COMMITS_MBOX_SHA256}" ]] ||
      ci::fail "commits.mbox digest mismatch in push-main"

    git am "${stage_dir}/commits.mbox"
    git merge-base --is-ancestor "${BASE_MAIN_SHA}" HEAD ||
      ci::fail "Applied patch series does not descend from ${BASE_MAIN_SHA}"

    if [[ -z "${SKIP_FETCH_HEAD_SHA:-}" ]]
    then
      git fetch --no-tags origin "${HEAD_SHA}"
    fi

    check_protected_paths "${BASE_MAIN_SHA}" "${HEAD_SHA}" "${allow_workflows}"

    repo_cwd="$(pwd -P)"
    verify_diff_file="${RUNNER_TEMP}/verify-diff.txt"
    git diff --name-only --no-renames "${HEAD_SHA}" HEAD >"${verify_diff_file}"
    while IFS= read -r changed_path
    do
      [[ -z "${changed_path}" ]] && continue
      if [[ "${changed_path}" == "README.md" ]]
      then
        bash "${CI_DIR}/verify-patch-policy.sh" verify-readme-git "${HEAD_SHA}" ||
          ci::fail "README.md modified outside auto-generated markers"
        PROVENANCE_REPO_ROOT="${repo_cwd}" README_BOTTLES_FILE="${repo_cwd}/README.md" \
          bash "${SCRIPTS_DIR}/update-readme-bottles.sh" --check ||
          ci::fail "README.md bottle provenance table does not match Formula/*.rb"
        if grep -Fq "<!-- BEGIN TAP_INVENTORY -->" README.md
        then
          TAP_DOCS_REPO_ROOT="${repo_cwd}" TAP_DOCS_README_FILE="${repo_cwd}/README.md" \
            bash "${SCRIPTS_DIR}/update-tap-docs.sh" --check --readme-only ||
            ci::fail "README.md tap inventory does not match Formula/*.rb and Casks/*.rb"
        fi
        continue
      fi
      if [[ "${changed_path}" == "ABOUT.md" ]]
      then
        bash "${CI_DIR}/verify-patch-policy.sh" verify-about-git "${HEAD_SHA}" ||
          ci::fail "ABOUT.md modified outside ABOUT_INVENTORY markers"
        TAP_DOCS_REPO_ROOT="${repo_cwd}" TAP_DOCS_ABOUT_FILE="${repo_cwd}/ABOUT.md" \
          bash "${SCRIPTS_DIR}/update-tap-docs.sh" --check --about-only ||
          ci::fail "ABOUT.md tap inventory does not match Formula/*.rb and Casks/*.rb"
        continue
      fi

      jq -e --arg path "${changed_path}" \
        'any(.bottles[]; ("Formula/" + .formula + ".rb") == $path)' \
        "${stage_dir}/release-map.json" >/dev/null ||
        ci::fail "Refusing to push unexpected file modification relative to reviewed HEAD_SHA: ${changed_path}"

      bash "${CI_DIR}/verify-patch-policy.sh" verify-formula-git "${HEAD_SHA}" "${changed_path}" ||
        ci::fail "Patch diff relative to HEAD_SHA modifies lines outside bottle do ... end in ${changed_path}"

      formula_name="$(basename "${changed_path}" .rb)"
      after_parsed="${RUNNER_TEMP}/after-parsed-${formula_name}.json"
      before_parsed="${RUNNER_TEMP}/before-parsed-${formula_name}.json"
      before_repo="${RUNNER_TEMP}/before-repo-${formula_name}"
      rm -rf -- "${before_repo}"
      mkdir -p -- "${before_repo}/Formula"
      git show "${HEAD_SHA}:${changed_path}" >"${before_repo}/${changed_path}"
      if grep -Eq '^[[:space:]]*bottle do$' "${before_repo}/${changed_path}"
      then
        parse_rc=0
        PROVENANCE_REPO_ROOT="${before_repo}" \
          bash "${SCRIPTS_DIR}/verify-provenance.sh" --parse-only --all-tags --json "${formula_name}" >"${before_parsed}" 2>/dev/null || parse_rc=$?
        if [[ "${parse_rc}" -ne 0 ]]
        then
          # Version/revision bumps retain the previous release's bottle block in HEAD_SHA;
          # treat stale pre-merge blocks as having zero reusable tags for the new version.
          printf '{"results":[]}\n' >"${before_parsed}"
        fi
      else
        printf '{"results":[]}\n' >"${before_parsed}"
      fi

      PROVENANCE_REPO_ROOT="${repo_cwd}" \
        bash "${SCRIPTS_DIR}/verify-provenance.sh" --parse-only --all-tags --json "${formula_name}" >"${after_parsed}" ||
        ci::fail "Failed to parse bottle metadata from merged ${changed_path}"

      jq -e \
        --slurpfile map "${stage_dir}/release-map.json" \
        --slurpfile before "${before_parsed}" \
        --arg f "${formula_name}" \
        '
          .ok == true
          and (.results as $after_res
            | ($after_res | length > 0)
            and ([$map[0].bottles[] | select(.formula == $f)] as $mapped
              | ($mapped | length > 0)
              and all($mapped[];
                . as $m
                | any($after_res[];
                    .bottle_tag == $m.tag
                    and .pkg_version == $m.pkg_version
                    and .release_tag == $m.release_tag
                    and .rebuild == $m.rebuild
                    and .brew_filename == $m.brew_filename
                    and .release_filename == $m.release_filename
                    and .expected_sha256 == $m.bottle_sha256
                    and .root_url == $m.root_url
                  )
              )
              and all($after_res[];
                . as $a
                | any($mapped[];
                    .tag == $a.bottle_tag
                    and .pkg_version == $a.pkg_version
                    and .release_tag == $a.release_tag
                    and .rebuild == $a.rebuild
                    and .brew_filename == $a.brew_filename
                    and .release_filename == $a.release_filename
                    and .bottle_sha256 == $a.expected_sha256
                    and .root_url == $a.root_url
                  )
                  or any($before[0].results[];
                    .bottle_tag == $a.bottle_tag
                    and .pkg_version == $a.pkg_version
                    and .release_tag == $a.release_tag
                    and .rebuild == $a.rebuild
                    and .brew_filename == $a.brew_filename
                    and .release_filename == $a.release_filename
                    and .expected_sha256 == $a.expected_sha256
                    and .root_url == $a.root_url
                  )
              )
            )
          )
        ' "${after_parsed}" >/dev/null ||
        ci::fail "Merged bottle metadata in ${changed_path} does not match signed release-map.json"
    done <"${verify_diff_file}"
    ;;

  publish-releases)
    ci::require_repo_slug "${GITHUB_REPOSITORY:-}"
    [[ -n "${RUNNER_TEMP:-}" && -d "${RUNNER_TEMP}" ]] || ci::fail "RUNNER_TEMP is not a directory"
    stage_dir="${RUNNER_TEMP}/publish-stage"
    published_tags_file="${RUNNER_TEMP}/published-release-tags.txt"
    : >"${published_tags_file}"

    raw_ids="${CREATED_DRAFT_IDS:-}"
    if [[ -n "${raw_ids}" ]]
    then
      IFS=',' read -r -a draft_ids <<<"${raw_ids}"
      for draft_id in ${draft_ids[@]+"${draft_ids[@]}"}
      do
        [[ -z "${draft_id}" ]] && continue
        ci::require_uint "${draft_id}" "draft release id"
        rel_info="$(gh api "repos/${GITHUB_REPOSITORY}/releases/${draft_id}")"
        is_draft="$(printf '%s\n' "${rel_info}" | jq -r '.draft // false')"
        rel_tag="$(printf '%s\n' "${rel_info}" | jq -r '.tag_name // empty')"
        if [[ "${is_draft}" == "true" && -n "${rel_tag}" ]] && jq -e --arg tag "${rel_tag}" 'any(.bottles[]; .release_tag == $tag)' "${stage_dir}/release-map.json" >/dev/null
        then
          gh api -X PATCH "repos/${GITHUB_REPOSITORY}/releases/${draft_id}" -F draft=false >/dev/null
          printf '%s\n' "${rel_tag}" >>"${published_tags_file}"
        fi
      done
    fi

    releases_json="$(
      set -e
      list_releases_json "${GITHUB_REPOSITORY}"
    )"
    release_tags_file="${RUNNER_TEMP}/publish-release-tags.txt"
    jq -r '.bottles[].release_tag' "${stage_dir}/release-map.json" | sort -u >"${release_tags_file}"
    while IFS= read -r release_tag
    do
      [[ -z "${release_tag}" ]] && continue
      ci::require_safe_filename "${release_tag}" "release_tag"
      if grep -Fxq -- "${release_tag}" "${published_tags_file}"
      then
        continue
      fi
      draft_id="$(
        printf '%s\n' "${releases_json}" |
          jq -r --arg tag "${release_tag}" '[.[] | select(.draft == true and .tag_name == $tag)] | first | .id // empty'
      )"
      if [[ -n "${draft_id}" ]]
      then
        ci::require_uint "${draft_id}" "draft release id"
        gh api -X PATCH "repos/${GITHUB_REPOSITORY}/releases/${draft_id}" -F draft=false >/dev/null
      fi
    done <"${release_tags_file}"
    ;;

  cleanup-drafts)
    ci::require_repo_slug "${GITHUB_REPOSITORY:-}"
    stage_dir="${RUNNER_TEMP:-}/publish-stage"
    [[ -f "${stage_dir}/release-map.json" ]] || exit 0
    raw_ids="${CREATED_DRAFT_IDS:-}"
    [[ -n "${raw_ids}" ]] || exit 0
    IFS=',' read -r -a draft_ids <<<"${raw_ids}"
    for draft_id in ${draft_ids[@]+"${draft_ids[@]}"}
    do
      [[ -z "${draft_id}" ]] && continue
      ci::require_uint "${draft_id}" "draft release id"
      rel_info="$(gh api "repos/${GITHUB_REPOSITORY}/releases/${draft_id}" || true)"
      [[ -n "${rel_info}" ]] || continue
      is_draft="$(printf '%s\n' "${rel_info}" | jq -r '.draft // false')"
      rel_tag="$(printf '%s\n' "${rel_info}" | jq -r '.tag_name // empty')"
      if [[ "${is_draft}" == "true" ]] && jq -e --arg tag "${rel_tag}" 'any(.bottles[]; .release_tag == $tag)' "${stage_dir}/release-map.json" >/dev/null
      then
        gh api -X DELETE "repos/${GITHUB_REPOSITORY}/releases/${draft_id}"
      fi
    done
    ;;

  verify-homebrew)
    [[ -n "${RUNNER_TEMP:-}" && -d "${RUNNER_TEMP}" ]] || ci::fail "RUNNER_TEMP is not a directory"
    export USER="${USER:-$(id -un)}"
    export XDG_CONFIG_HOME="${XDG_CONFIG_HOME:-${RUNNER_TEMP}/brew-verify-xdg}"
    export HOMEBREW_USER_CONFIG_HOME="${HOMEBREW_USER_CONFIG_HOME:-${XDG_CONFIG_HOME}/homebrew}"
    mkdir -p -- "${XDG_CONFIG_HOME}" "${HOMEBREW_USER_CONFIG_HOME}"
    brew trust --tap artagon/aitools

    stage_dir="${RUNNER_TEMP}/publish-stage"
    while IFS=$'\t' read -r formula tag
    do
      [[ -z "${formula}" ]] && continue
      ci::require_formula_name "${formula}" "formula"
      ci::require_bottle_tag "${tag}" "bottle_tag"
      verify_out="${RUNNER_TEMP}/brew-verify-${formula}-${tag}.json"
      brew verify \
        --quiet \
        "--bottle-tag=${tag}" \
        --force \
        --json \
        "artagon/aitools/${formula}" >"${verify_out}"
      jq -e 'type == "array" and length == 1' "${verify_out}" >/dev/null
    done < <(jq -r '.bottles[] | [.formula, .tag] | @tsv' "${stage_dir}/release-map.json" | sort -u)
    ;;

  close-pr)
    ci::require_repo_slug "${GITHUB_REPOSITORY:-}"
    ci::require_uint "${PULL_REQUEST:-}" "pull_request"
    ci::require_sha40 "${HEAD_SHA:-}" "head_sha"

    published_sha="$(git rev-parse HEAD)"
    ci::require_sha40 "${published_sha}" "published_sha"
    pr="$(gh pr view "${PULL_REQUEST}" --repo "${GITHUB_REPOSITORY}" \
      --json state,isCrossRepository,baseRefName,headRefOid)"
    if is_open_target_pr "${pr}" "${HEAD_SHA}"
    then
      gh pr close "${PULL_REQUEST}" \
        --repo "${GITHUB_REPOSITORY}" \
        --comment "Published bottles and build provenance on \`main\` at ${published_sha} (from reviewed head ${HEAD_SHA})."
    fi
    ;;

  *)
    ci::fail "Unknown subcommand: ${subcmd}"
    ;;
esac
