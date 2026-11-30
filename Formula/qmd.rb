class Qmd < Formula
  desc "On-device hybrid BM25 and vector search CLI and MCP server"
  homepage "https://github.com/tobi/qmd"
  url "https://github.com/tobi/qmd/archive/refs/tags/v2.9.0.tar.gz"
  sha256 "e4319774537584cf566ea7e4da424716013a8fb136f76a0775fa4830e8337ea1"
  license "MIT"
  revision 2
  head "https://github.com/tobi/qmd.git", branch: "main"

  livecheck do
    url :stable
    strategy :github_latest
  end

  bottle do
    root_url "https://github.com/artagon/homebrew-aitools/releases/download/qmd-2.9.0_2"
    sha256 cellar: :any, arm64_tahoe:  "3ccef1e3a7a3a454227ff0e2b51ab71dacd86e77bc270fb5b1e570300fe8be21"
    sha256 cellar: :any, arm64_linux:  "534cb3b5359858684ff18a181986031141ada295bb87deebaab252d26071d2b2"
    sha256 cellar: :any, x86_64_linux: "a33a1fa2db2d470d8e42993e414e830f8328b192ddd8755103cb4caa699ddb0e"
  end

  depends_on "python@3.13" => :build
  depends_on "node"

  resource "artagon-plugins" do
    url "https://github.com/artagon/homebrew-aitools/archive/a5991662d1904fae839527a0f184222967280c71.tar.gz"
    sha256 "295342f5e14cdb13f3d7827f6a819d689622d902fe71213e4370d15d5609b9ca"
  end

  def install
    ENV["NODE_LLAMA_CPP_SKIP_DOWNLOAD"] = "true"

    # Remove bun/pnpm lockfiles so bin/qmd selects Homebrew's Node runtime deterministically.
    rm ["bun.lock", "pnpm-lock.yaml"]

    # Upstream npm package bundles skills/qmd/SKILL.md for `qmd skill show`.
    File.open("skills/qmd/SKILL.md", "a") do |skill|
      skill.write <<~MARKDOWN

        ## Choosing an embedding profile on an M2 Pro

        On an M2 Pro with 32 GiB of unified memory, prefer `qwen3` (Qwen3-Embedding 0.6B)
        for interactive code search. Choose `default` (EmbeddingGemma 300M) when frequent
        bulk re-indexing makes embedding speed the priority. Both profiles use the same
        reranker and query expansion model.

        In QMD 2.9.0, both Q8_0 models ran on Metal with two parallel embedding workers.
        The test used 13 Markdown documents from this tap, two full embedding runs per
        profile, and five vector-only queries with reranking disabled.

        | M2 Pro measurement | `qwen3` | `default` |
        | --- | ---: | ---: |
        | Time to embed all 13 documents | 6.2–6.6 s | 2.9–3.6 s |
        | Median query time including CLI startup | 1.32 s | 1.41 s |
        | Expected document ranked first | 4 of 5 | 4 of 5 |
        | Expected document in the top two | 5 of 5 | 5 of 5 |

        The local queries tested documentation search. On the published MTEB(Code)
        benchmark, Qwen3 scored 74.57 and EmbeddingGemma scored 68.14.
        [EmbeddingGemma paper, Table 5](https://arxiv.org/html/2509.20354v1#S4.T5)

        To switch profiles with the tap helper, run `qmd-setup --model-profile qwen3`
        or `qmd-setup --model-profile default`. Then run `qmd embed` to rebuild vectors
        for the selected model and `qmd doctor` to check embedding freshness.
      MARKDOWN
    end

    # Compile TypeScript dist/ first, then pack and install production + native addons into libexec.
    system "npm", "install", *std_npm_args(prefix: false)
    system "npm", "run", "build"
    system "npm", "install", *std_npm_args(ignore_scripts: false)

    # Prune prebuilt native Node addons: drop prebuilds/ completely when node-gyp
    # already compiled build/Release/ from source, and drop foreign OS/CPU prebuilds otherwise.
    os_tag = OS.mac? ? "darwin" : "linux"
    arch_tag = Hardware::CPU.arm? ? "arm64" : "x64"
    native_tag = "#{os_tag}-#{arch_tag}"
    (libexec/"lib/node_modules/@tobilu/qmd/node_modules").glob("**/prebuilds").each do |prebuilds_dir|
      next unless prebuilds_dir.directory?

      if (prebuilds_dir.parent/"build/Release").directory?
        rm_r(prebuilds_dir)
        next
      end

      prebuilds_dir.children.each do |entry|
        name = entry.basename.to_s
        next if name == native_tag || name.start_with?("#{native_tag}.")

        entry.directory? ? rm_r(entry) : rm(entry)
      end
    end

    # Retain only the host platform's CPU @node-llama-cpp addon (or Metal on Apple Silicon),
    # removing foreign-architecture and optional CUDA/Vulkan GPU addon packages.
    native_llama_pkg = if OS.mac?
      Hardware::CPU.arm? ? "mac-arm64-metal" : "mac-x64"
    else
      Hardware::CPU.arm? ? "linux-arm64" : "linux-x64"
    end
    (libexec/"lib/node_modules/@tobilu/qmd/node_modules/@node-llama-cpp").glob("*").each do |pkg_dir|
      next if !pkg_dir.directory? || pkg_dir.basename.to_s == native_llama_pkg

      rm_r(pkg_dir)
    end

    apm_dir = pkgshare/"apm/#{name}"
    apm_dir.mkpath
    resource("artagon-plugins").stage do
      cp_r "plugins/artagon-qmd/skills", apm_dir/"skills"
      (pkgshare/"plugins").mkpath
      cp_r "plugins/artagon-qmd", pkgshare/"plugins/artagon-qmd"
    end
    chmod 0755, [
      apm_dir/"skills/qmd-setup/scripts/qmd-doctor.sh",
      pkgshare/"plugins/artagon-qmd/skills/qmd-setup/scripts/qmd-doctor.sh",
    ]
    inreplace [
      apm_dir/"skills/qmd-setup/references/install-harnesses.md",
      pkgshare/"plugins/artagon-qmd/skills/qmd-setup/references/install-harnesses.md",
    ],
              "installs\n> the upstream `qmd` skill (`pkgshare/skills/qmd`) bundled by",
              "symlinks\n> `qmd-search`, `qmd-setup`, and `qmd-troubleshoot` (`pkgshare/skills`) bundled by"
    (apm_dir/"apm.yml").write <<~YAML
      name: qmd
      version: "#{version}"
      description: "Local Markdown knowledge-base hybrid search, Apple Silicon Metal setup, daemon configuration, and troubleshooting for qmd."
      author: Artagon
      license: MIT
      dependencies:
        apm: []
        mcp: []
        lsp: []
      includes:
        - skills
    YAML
    pkgshare.install_symlink apm_dir/"skills" => "skills"

    node_bin = formula_opt_bin("node")/"node"
    (bin/"qmd").write <<~SH
      #!/bin/bash
      # Target contract: macOS /bin/bash 3.2+ wrapper.
      set -euo pipefail
      export QMD_SOURCE_MODE="0"
      exec "#{node_bin}" "#{libexec}/lib/node_modules/@tobilu/qmd/bin/qmd" "$@"
    SH
    chmod 0755, bin/"qmd"

    qmd_setup_header = <<~SH
      #!/bin/bash
      # Target contract: macOS /bin/bash 3.2+ opt-in setup helper for QMD.
      # shellcheck disable=SC2310,SC2312
      set -euo pipefail

      QMD_BIN="${QMD_SETUP_QMD_BIN:-#{opt_bin}/qmd}"
      QMD_NODE_BIN="${QMD_SETUP_NODE_BIN:-#{node_bin}}"
      QMD_LIBEXEC="${QMD_SETUP_LIBEXEC:-#{opt_libexec}}"
      QMD_PKGSHARE="${QMD_PKGSHARE:-#{opt_pkgshare}}"
      QMD_HOMEBREW_BIN="${QMD_SETUP_HOMEBREW_BIN:-#{HOMEBREW_PREFIX}/bin}"
    SH

    qmd_setup_body = <<~'SH'
      readonly DEFAULT_EMBED_MODEL="hf:ggml-org/embeddinggemma-300M-GGUF/embeddinggemma-300M-Q8_0.gguf"
      readonly QWEN3_EMBED_MODEL="hf:Qwen/Qwen3-Embedding-0.6B-GGUF/Qwen3-Embedding-0.6B-Q8_0.gguf"
      readonly SHARED_RERANK_MODEL="hf:ggml-org/Qwen3-Reranker-0.6B-Q8_0-GGUF/qwen3-reranker-0.6b-q8_0.gguf"
      readonly SHARED_GENERATE_MODEL="hf:tobil/qmd-query-expansion-1.7B-gguf/qmd-query-expansion-1.7B-q4_k_m.gguf"

      readonly SAFE_SKILL_NAME_RE='^[A-Za-z0-9][A-Za-z0-9._-]*$'
      readonly POS_INT_RE='^[1-9][0-9]*$'

      readonly MCP_LABEL="com.artagon.qmd-mcp"
      readonly REFRESH_LABEL="com.artagon.qmd-refresh"

      usage() {
        cat <<'EOF'
      Usage: qmd-setup [OPTIONS]

      Opt-in setup helper for QMD (artagon/aitools/qmd).
      Installing or upgrading the Homebrew formula mutates zero user files; run this
      helper explicitly to configure models, agent skills, or macOS LaunchAgents.

      Actions:
        --model-profile PROFILE   Write/update models in index.yml: default | qwen3
                                  (preserves existing collections and context)
        --pull                    Download active GGUF models (env -u CI qmd pull)
        --install-skills          Install bundled QMD skill symlinks (.qmd-manifest-v1)
        --install-launchagents    Install macOS LaunchAgents (qmd-mcp + qmd-refresh)
        --uninstall-launchagents  Unload and remove macOS LaunchAgents
        --print-mcp               Print loopback HTTP and stdio MCP config snippets
        --doctor                  Run `env -u CI qmd doctor`
        --list                    List detected coding-agent CLIs without mutating

      Skill Targets (used with --install-skills):
        --all                     Install for all detected agent CLIs (default if none given)
        --claude                  Claude Code                  (~/.claude/skills)
        --codex                   OpenAI Codex                 (~/.agents/skills)
        --agy                     Google Antigravity (Agy)     (~/.gemini/antigravity-cli/skills)
        --kimi                    Moonshot Kimi Code           (~/.kimi-code/skills)
        --grok                    Grok CLI                     (~/.grok/skills)
        --copilot                 GitHub Copilot CLI           (~/.copilot/skills)
        --opencode                OpenCode                     (~/.config/opencode/skills)
        --gemini                  Gemini CLI                   (~/.gemini/skills)
        --qwen                    Qwen Code                    (~/.qwen/skills)
        --shared                  Cross-Agent shared root      (~/.agents/skills)

      LaunchAgent & Tuning Options:
        --port PORT               Loopback HTTP MCP port (1024-65535; default: 8181)
        --refresh-interval SECS   Periodic refresh StartInterval (>= 60; default: 1800)
        --parallelism N           Override QMD_EMBED_PARALLELISM (1-8; default: RAM auto-sized)
        --skip-refresh            Install only com.artagon.qmd-mcp (skip com.artagon.qmd-refresh)
        --no-load                 Generate and plutil-lint plists without launchctl load/unload
        --allow-tcc-paths         Override macOS TCC guard on ~/Documents, ~/Desktop, ~/Downloads

      General Options:
        --dry-run                 Preview actions without writing files or running pull/doctor/launchctl
        -h, --help                Show this help message

      Examples:
        qmd-setup --model-profile qwen3 --pull --install-launchagents --install-skills --doctor
        qmd-setup --install-skills --claude --codex
        qmd-setup --install-launchagents --port 8181 --skip-refresh
        qmd-setup --print-mcp --port 8181
      EOF
      }

      canonicalize_dir() {
        (cd "$1" && pwd -P)
      }

      find_cmd() {
        local name="$1"
        local fallback="$2"
        local resolved=""
        if resolved="$(command -v "${name}" 2>/dev/null)" && [[ -n "${resolved}" ]]
        then
          printf '%s\n' "${resolved}"
          return 0
        fi
        if [[ -x "${fallback}" ]]
        then
          printf '%s\n' "${fallback}"
          return 0
        fi
        return 1
      }

      qmd_config_dir() {
        if [[ -n "${QMD_CONFIG_DIR:-}" ]]
        then
          printf '%s\n' "${QMD_CONFIG_DIR}"
        else
          printf '%s\n' "${XDG_CONFIG_HOME:-${HOME}/.config}/qmd"
        fi
      }

      xml_escape() {
        local input="$1"
        local out="" ch="" i=0 len="${#input}"
        while [[ "${i}" -lt "${len}" ]]
        do
          ch="${input:${i}:1}"
          case "${ch}" in
            '&') out="${out}&amp;" ;;
            '<') out="${out}&lt;" ;;
            '>') out="${out}&gt;" ;;
            *) out="${out}${ch}" ;;
          esac
          i=$((i + 1))
        done
        printf '%s' "${out}"
      }

      sh_single_quote() {
        local input="$1"
        local out="'" ch="" i=0 len="${#input}"
        while [[ "${i}" -lt "${len}" ]]
        do
          ch="${input:${i}:1}"
          if [[ "${ch}" = "'" ]]
          then
            out="${out}'\"'\"'"
          else
            out="${out}${ch}"
          fi
          i=$((i + 1))
        done
        printf "%s'" "${out}"
      }

      validate_uint_range() {
        local flag="$1"
        local val="$2"
        local min_val="$3"
        local max_val="$4"
        if [[ ! "${val}" =~ ${POS_INT_RE} ]]
        then
          echo "Error: ${flag} must be a positive integer (got: ${val})" >&2
          exit 2
        fi
        if [[ "${#val}" -gt 10 ]] || [[ "${val}" -lt "${min_val}" ]] || [[ "${val}" -gt "${max_val}" ]]
        then
          echo "Error: ${flag} must be between ${min_val} and ${max_val} (got: ${val})" >&2
          exit 2
        fi
      }

      # ── Agent CLI Detection (aligned with scripts/install-agent-skills.sh) ──
      detect_claude() {
        command -v claude >/dev/null 2>&1 || [[ -d "${HOME}/.claude" ]]
      }

      detect_codex() {
        command -v codex >/dev/null 2>&1 || [[ -d "${CODEX_HOME:-${HOME}/.codex}" ]]
      }

      detect_agy() {
        command -v agy >/dev/null 2>&1 || [[ -d "${AGY_SKILLS_DIR:-${HOME}/.gemini/antigravity-cli/skills}" ]] || [[ -d "${HOME}/.gemini" ]]
      }

      detect_kimi() {
        command -v kimi >/dev/null 2>&1 || [[ -d "${KIMI_CODE_HOME:-${HOME}/.kimi-code}" ]]
      }

      detect_grok() {
        command -v grok >/dev/null 2>&1 || [[ -d "${GROK_HOME:-${HOME}/.grok}" ]]
      }

      detect_copilot() {
        command -v copilot >/dev/null 2>&1 || [[ -d "${COPILOT_HOME:-${HOME}/.copilot}" ]]
      }

      detect_opencode() {
        command -v opencode >/dev/null 2>&1 ||
          [[ -d "${XDG_CONFIG_HOME:-${HOME}/.config}/opencode" ]] ||
          { [[ -n "${OPENCODE_SKILLS_DIR:-}" ]] && [[ -d "${OPENCODE_SKILLS_DIR}" ]]; }
      }

      detect_gemini() {
        local gemini_home="${GEMINI_HOME:-${HOME}/.gemini}"
        command -v gemini >/dev/null 2>&1 ||
          [[ -d "${gemini_home}/extensions" ]] ||
          [[ -f "${gemini_home}/settings.json" ]] ||
          [[ -d "${gemini_home}/skills" ]] ||
          { [[ -n "${GEMINI_SKILLS_DIR:-}" ]] && [[ -d "${GEMINI_SKILLS_DIR}" ]]; }
      }

      detect_qwen() {
        command -v qwen >/dev/null 2>&1 || [[ -d "${QWEN_HOME:-${HOME}/.qwen}" ]]
      }

      list_agent_clis() {
        echo "Detected Agent CLIs:"
        printf "  %-12s %-12s %s\n" "CLI" "Status" "Skills Target Path"
        printf "  %-12s %-12s %s\n" "---" "------" "------------------"
        printf "  %-12s %-12s %s\n" "claude" "$(detect_claude && echo 'installed' || echo 'not found')" "${HOME}/.claude/skills"
        printf "  %-12s %-12s %s\n" "codex" "$(detect_codex && echo 'installed' || echo 'not found')" "${AGENTS_HOME:-${HOME}/.agents}/skills"
        printf "  %-12s %-12s %s\n" "agy" "$(detect_agy && echo 'installed' || echo 'not found')" "${AGY_SKILLS_DIR:-${HOME}/.gemini/antigravity-cli/skills}"
        printf "  %-12s %-12s %s\n" "kimi" "$(detect_kimi && echo 'installed' || echo 'not found')" "${KIMI_CODE_HOME:-${HOME}/.kimi-code}/skills"
        printf "  %-12s %-12s %s\n" "grok" "$(detect_grok && echo 'installed' || echo 'not found')" "${GROK_HOME:-${HOME}/.grok}/skills"
        printf "  %-12s %-12s %s\n" "copilot" "$(detect_copilot && echo 'installed' || echo 'not found')" "${COPILOT_HOME:-${HOME}/.copilot}/skills"
        printf "  %-12s %-12s %s\n" "opencode" "$(detect_opencode && echo 'installed' || echo 'not found')" "${OPENCODE_SKILLS_DIR:-${XDG_CONFIG_HOME:-${HOME}/.config}/opencode/skills}"
        printf "  %-12s %-12s %s\n" "gemini" "$(detect_gemini && echo 'installed' || echo 'not found')" "${GEMINI_SKILLS_DIR:-${GEMINI_HOME:-${HOME}/.gemini}/skills}"
        printf "  %-12s %-12s %s\n" "qwen" "$(detect_qwen && echo 'installed' || echo 'not found')" "${QWEN_HOME:-${HOME}/.qwen}/skills"
      }

      # ── Manifest-Tracked Skill Installation ─────────────────────────────────
      install_qmd_skills_to_dest() {
        local label="$1"
        local dest="$2"
        local dry_run="$3"

        if [[ ! -d "${QMD_PKGSHARE}/skills" ]]
        then
          echo "Error: No bundled skills directory found for qmd at ${QMD_PKGSHARE}/skills" >&2
          return 1
        fi

        local canonical_pkgshare=""
        canonical_pkgshare="$(canonicalize_dir "${QMD_PKGSHARE}")"
        local skills_root="${canonical_pkgshare}/skills"

        local -a skill_dirs=()
        local skill_md="" skill_dir="" skill_name=""
        shopt -s nullglob
        for skill_md in "${skills_root}"/*/SKILL.md
        do
          [[ -f "${skill_md}" ]] || continue
          skill_dir="$(dirname "${skill_md}")"
          skill_name="$(basename "${skill_dir}")"
          if [[ ! "${skill_name}" =~ ${SAFE_SKILL_NAME_RE} ]]
          then
            shopt -u nullglob
            echo "Error: Unsafe skill directory name in bundle: ${skill_name}" >&2
            return 1
          fi
          skill_dirs+=("${skill_dir}")
        done
        shopt -u nullglob

        if [[ "${#skill_dirs[@]}" -eq 0 ]]
        then
          echo "Error: No SKILL.md bundles found for qmd under ${skills_root}" >&2
          return 1
        fi

        local manifest="${dest}/.qmd-manifest-v1"
        if [[ -L "${manifest}" ]]
        then
          echo "Error: Refusing to follow symlinked manifest ${manifest}" >&2
          return 1
        fi

        # Pre-check all target paths before mutating any destination entry.
        local target_link=""
        for skill_dir in "${skill_dirs[@]}"
        do
          skill_name="$(basename "${skill_dir}")"
          target_link="${dest}/${skill_name}"
          if [[ -e "${target_link}" ]] && [[ ! -L "${target_link}" ]]
          then
            echo "Error: Refusing to overwrite non-symlink skill path ${target_link}" >&2
            return 1
          fi
        done

        if [[ "${dry_run}" -eq 1 ]]
        then
          echo "[dry-run] Would install QMD skills for ${label} (${dest}) with manifest ${manifest}"
          for skill_dir in "${skill_dirs[@]}"
          do
            skill_name="$(basename "${skill_dir}")"
            echo "[dry-run]   ln -sfn ${skill_dir} ${dest}/${skill_name}"
          done
          return 0
        fi

        echo "==> Installing QMD skills for ${label} (${dest})..."
        mkdir -p "${dest}"

        local tmp_manifest=""
        tmp_manifest="$(mktemp "${dest}/.qmd-manifest-v1.XXXXXX")"
        printf 'version=1\n' >"${tmp_manifest}"

        for skill_dir in "${skill_dirs[@]}"
        do
          skill_name="$(basename "${skill_dir}")"
          target_link="${dest}/${skill_name}"
          ln -sfn "${skill_dir}" "${target_link}"
          printf 'skill=%s\n' "${skill_name}" >>"${tmp_manifest}"
        done

        if [[ -f "${manifest}" ]] && [[ ! -L "${manifest}" ]]
        then
          local line="" old_skill="" still_present=0 cur_dir="" old_target=""
          while IFS= read -r line || [[ -n "${line}" ]]
          do
            [[ "${line}" == skill=* ]] || continue
            old_skill="${line#skill=}"
            if [[ ! "${old_skill}" =~ ${SAFE_SKILL_NAME_RE} ]]
            then
              continue
            fi
            still_present=0
            for cur_dir in "${skill_dirs[@]}"
            do
              if [[ "$(basename "${cur_dir}")" = "${old_skill}" ]]
              then
                still_present=1
                break
              fi
            done
            if [[ "${still_present}" -eq 0 ]] && [[ -L "${dest}/${old_skill}" ]]
            then
              old_target="$(readlink "${dest}/${old_skill}" 2>/dev/null || true)"
              if [[ ! -e "${dest}/${old_skill}" ]] ||
                 [[ "${old_target}" == "${canonical_pkgshare}/"* ]] ||
                 [[ "${old_target}" == */share/qmd/* ]]
              then
                rm -f -- "${dest}/${old_skill}"
              fi
            fi
          done <"${manifest}"
        fi

        mv "${tmp_manifest}" "${manifest}"
      }

      # ── YAML Profile Update (Node + bundled yaml, with Ruby stdlib fallback) ─
      update_model_profile() {
        local profile="$1"
        local dry_run="$2"
        local embed_uri=""
        case "${profile}" in
          default) embed_uri="${DEFAULT_EMBED_MODEL}" ;;
          qwen3) embed_uri="${QWEN3_EMBED_MODEL}" ;;
          *)
            echo "Error: Unknown model profile: ${profile} (expected default or qwen3)" >&2
            return 2
            ;;
        esac

        local config_dir=""
        config_dir="$(qmd_config_dir)"
        local config_file="${config_dir}/index.yml"
        local pkg_json="${QMD_LIBEXEC}/lib/node_modules/@tobilu/qmd/package.json"

        if [[ -x "${QMD_NODE_BIN}" ]] && [[ -f "${pkg_json}" ]]
        then
          "${QMD_NODE_BIN}" --input-type=module - \
            "${pkg_json}" "${config_file}" "${embed_uri}" "${SHARED_RERANK_MODEL}" "${SHARED_GENERATE_MODEL}" "${dry_run}" <<'NODE'
      import {
        closeSync, existsSync, fchmodSync, fsyncSync, lstatSync, mkdirSync,
        openSync, readFileSync, readlinkSync, renameSync, statSync, unlinkSync, writeSync,
      } from "node:fs";
      import { basename, dirname, isAbsolute, join, resolve } from "node:path";
      import { randomBytes } from "node:crypto";
      import { createRequire } from "node:module";

      const [pkgJsonPath, configFile, embedUri, rerankUri, generateUri, dryRun] = process.argv.slice(2);
      const require = createRequire(pkgJsonPath);
      const YAML = require("yaml");

      function resolveWriteTarget(filePath) {
        let current = filePath;
        for (let hop = 0; hop <= 16; hop++) {
          let st;
          try {
            st = lstatSync(current);
          } catch (err) {
            if (err && err.code === "ENOENT") return current;
            throw err;
          }
          if (!st.isSymbolicLink()) return current;
          const link = readlinkSync(current);
          current = isAbsolute(link) ? link : resolve(dirname(current), link);
        }
        throw new Error(`Too many symlinks while resolving ${filePath}`);
      }

      const target = resolveWriteTarget(configFile);
      let raw = "";
      if (existsSync(target)) {
        raw = readFileSync(target, "utf8");
      }

      let doc;
      if (raw.trim() === "") {
        doc = new YAML.Document({
          collections: {},
          models: { embed: embedUri, rerank: rerankUri, generate: generateUri },
        });
      } else {
        doc = YAML.parseDocument(raw);
        if (doc.errors && doc.errors.length > 0) {
          console.error(`Error: Failed to parse ${configFile}: ${doc.errors[0].message}`);
          process.exit(1);
        }
        if (doc.contents === null) {
          doc = new YAML.Document({
            collections: {},
            models: { embed: embedUri, rerank: rerankUri, generate: generateUri },
          });
        } else if (!YAML.isMap(doc.contents)) {
          console.error(`Error: ${configFile} root must be a YAML mapping.`);
          process.exit(1);
        } else {
          const existingModels = doc.get("models", true);
          const isNullModels =
            existingModels === undefined ||
            existingModels === null ||
            (YAML.isScalar(existingModels) && existingModels.value === null);
          if (!isNullModels && !YAML.isMap(existingModels)) {
            console.error(`Error: Existing 'models' key in ${configFile} must be a YAML mapping.`);
            process.exit(1);
          }
          if (isNullModels) {
            doc.set("models", { embed: embedUri, rerank: rerankUri, generate: generateUri });
          } else {
            doc.setIn(["models", "embed"], embedUri);
            doc.setIn(["models", "rerank"], rerankUri);
            doc.setIn(["models", "generate"], generateUri);
          }
        }
      }

      if (dryRun === "1") {
        process.exit(0);
      }

      let out = String(doc);
      if (!out.endsWith("\n")) out += "\n";

      const dir = dirname(target);
      mkdirSync(dir, { recursive: true });
      let mode;
      try {
        mode = statSync(target).mode & 0o777;
      } catch (err) {
        if (!err || err.code !== "ENOENT") throw err;
      }

      const tmpPath = join(dir, `.${basename(target)}.${process.pid}.${randomBytes(6).toString("hex")}.tmp`);
      const bytes = Buffer.from(out, "utf8");
      let fd;
      try {
        fd = openSync(tmpPath, "wx", mode ?? 0o666);
        if (mode !== undefined) fchmodSync(fd, mode);
        let offset = 0;
        while (offset < bytes.length) {
          offset += writeSync(fd, bytes, offset, bytes.length - offset);
        }
        fsyncSync(fd);
        closeSync(fd);
        fd = undefined;
        renameSync(tmpPath, target);
      } catch (err) {
        if (fd !== undefined) {
          try { closeSync(fd); } catch {}
        }
        try { unlinkSync(tmpPath); } catch {}
        throw err;
      }
      NODE
        else
          local ruby_bin=""
          ruby_bin="$(find_cmd ruby /usr/bin/ruby || true)"
          if [[ -z "${ruby_bin}" ]]
          then
            echo "Error: Neither QMD's Node runtime/yaml package nor ruby is available to update ${config_file}." >&2
            return 1
          fi
          "${ruby_bin}" -ryaml -rfileutils -rsecurerandom - \
            "${config_file}" "${embed_uri}" "${SHARED_RERANK_MODEL}" "${SHARED_GENERATE_MODEL}" "${dry_run}" <<'RUBY'
      config_file, embed_uri, rerank_uri, generate_uri, dry_run = ARGV

      def resolve_write_target(path)
        current = path
        17.times do
          begin
            st = File.lstat(current)
          rescue Errno::ENOENT
            return current
          end
          return current unless st.symlink?
          link = File.readlink(current)
          current = Pathname.new(link).absolute? ? link : File.expand_path(link, File.dirname(current))
        end
        abort("Error: Too many symlinks while resolving #{path}")
      end

      require "pathname"
      target = resolve_write_target(config_file)
      data = nil
      if File.exist?(target)
        raw = File.read(target)
        unless raw.strip.empty?
          begin
            data = YAML.safe_load(raw, aliases: false)
          rescue StandardError => e
            abort("Error: Failed to parse #{config_file}: #{e.message}")
          end
          unless data.nil? || data.is_a?(Hash)
            abort("Error: #{config_file} root must be a YAML mapping.")
          end
        end
      end

      data = { "collections" => {} } if data.nil?
      if data.key?("models") && !data["models"].nil? && !data["models"].is_a?(Hash)
        abort("Error: Existing 'models' key in #{config_file} must be a YAML mapping.")
      end
      models = (data["models"] || {}).dup
      models["embed"] = embed_uri
      models["rerank"] = rerank_uri
      models["generate"] = generate_uri
      data["models"] = models

      exit 0 if dry_run == "1"

      dir = File.dirname(target)
      FileUtils.mkdir_p(dir)
      mode = File.exist?(target) ? (File.stat(target).mode & 0o777) : nil
      tmp_path = File.join(dir, ".#{File.basename(target)}.#{Process.pid}.#{SecureRandom.hex(6)}.tmp")
      begin
        File.open(tmp_path, File::WRONLY | File::CREAT | File::EXCL, mode || 0o666) do |f|
          f.chmod(mode) if mode
          f.write(YAML.dump(data))
          f.fsync
        end
        File.rename(tmp_path, target)
      rescue StandardError
        File.unlink(tmp_path) if File.exist?(tmp_path)
        raise
      end
      RUBY
        fi

        if [[ "${dry_run}" -eq 1 ]]
        then
          echo "[dry-run] Would set model profile '${profile}' in ${config_file}:"
          echo "[dry-run]   embed:    ${embed_uri}"
          echo "[dry-run]   rerank:   ${SHARED_RERANK_MODEL}"
          echo "[dry-run]   generate: ${SHARED_GENERATE_MODEL}"
          return 0
        fi

        echo "==> Updated model profile '${profile}' in ${config_file}"
        echo "    embed:    ${embed_uri}"
        echo "    rerank:   ${SHARED_RERANK_MODEL}"
        echo "    generate: ${SHARED_GENERATE_MODEL}"

        local db_path="${XDG_CACHE_HOME:-${HOME}/.cache}/qmd/index.sqlite"
        if [[ -f "${db_path}" ]]
        then
          echo "Note: Existing index found at ${db_path}. If you switched embedding models, run:"
          echo "  env -u CI -u QMD_METAL_KEEP_RESIDENCY ${QMD_BIN} embed -f --chunk-strategy auto"
        fi
      }

      # ── macOS TCC Guard for com.artagon.qmd-refresh ─────────────────────────
      # Returns: 0 if clean, 3 if TCC-protected collection paths found, 1 on parse/runtime error.
      check_tcc_paths() {
        local config_file="$1"
        if [[ ! -f "${config_file}" ]]
        then
          return 0
        fi

        local pkg_json="${QMD_LIBEXEC}/lib/node_modules/@tobilu/qmd/package.json"
        if [[ -x "${QMD_NODE_BIN}" ]] && [[ -f "${pkg_json}" ]]
        then
          "${QMD_NODE_BIN}" --input-type=module - "${pkg_json}" "${config_file}" "${HOME}" <<'NODE'
      import { existsSync, readFileSync, realpathSync } from "node:fs";
      import { resolve } from "node:path";
      import { createRequire } from "node:module";

      const [pkgJsonPath, configFile, homeEnv] = process.argv.slice(2);
      const require = createRequire(pkgJsonPath);
      const YAML = require("yaml");

      const raw = readFileSync(configFile, "utf8");
      if (raw.trim() === "") process.exit(0);

      let parsed;
      try {
        parsed = YAML.parse(raw);
      } catch (err) {
        console.error(`Error: Failed to parse ${configFile} for macOS TCC check: ${err.message}`);
        process.exit(1);
      }
      if (parsed === null || parsed === undefined) process.exit(0);
      if (typeof parsed !== "object" || Array.isArray(parsed)) {
        console.error(`Error: ${configFile} root must be a YAML mapping.`);
        process.exit(1);
      }

      const collections = parsed.collections;
      if (collections === undefined || collections === null) process.exit(0);
      if (typeof collections !== "object" || Array.isArray(collections)) {
        console.error(`Error: 'collections' in ${configFile} must be a YAML mapping.`);
        process.exit(1);
      }

      const homeRoots = new Set();
      const homeNorm = resolve(homeEnv);
      homeRoots.add(homeNorm);
      try {
        if (existsSync(homeNorm)) homeRoots.add(realpathSync(homeNorm));
      } catch {}

      const protectedLower = [];
      for (const h of homeRoots) {
        const base = h === "/" ? "" : h.replace(/\/+$/, "");
        for (const folder of ["Documents", "Desktop", "Downloads"]) {
          protectedLower.push(`${base}/${folder}`.toLowerCase());
        }
      }

      function expandPath(p) {
        if (p === "~") return homeNorm;
        if (p.startsWith("~/")) return resolve(homeNorm, p.slice(2));
        return resolve(p);
      }

      const hits = [];
      for (const [name, col] of Object.entries(collections)) {
        if (!col || typeof col !== "object" || typeof col.path !== "string" || col.path.trim() === "") {
          continue;
        }
        const orig = col.path.trim();
        const candidates = [expandPath(orig)];
        try {
          if (existsSync(candidates[0])) {
            const real = realpathSync(candidates[0]);
            if (!candidates.includes(real)) candidates.push(real);
          }
        } catch {}

        let matched = false;
        for (const cand of candidates) {
          const lower = cand.replace(/\/+$/, "").toLowerCase();
          for (const prot of protectedLower) {
            if (
              lower === "" ||
              lower === prot ||
              lower.startsWith(`${prot}/`) ||
              prot.startsWith(`${lower}/`)
            ) {
              matched = true;
              break;
            }
          }
          if (matched) break;
        }
        if (matched) {
          hits.push(`  - ${name}: ${orig}`);
        }
      }

      if (hits.length > 0) {
        process.stdout.write(`${hits.join("\n")}\n`);
        process.exit(3);
      }
      NODE
          return $?
        fi

        local ruby_bin=""
        ruby_bin="$(find_cmd ruby /usr/bin/ruby || true)"
        if [[ -z "${ruby_bin}" ]]
        then
          echo "Error: Neither QMD's Node runtime/yaml package nor ruby is available to inspect ${config_file} for macOS TCC paths." >&2
          return 1
        fi
        "${ruby_bin}" -ryaml -rpathname - "${config_file}" "${HOME}" <<'RUBY'
      config_file, home_env = ARGV
      raw = File.read(config_file)
      exit 0 if raw.strip.empty?

      begin
        parsed = YAML.safe_load(raw, aliases: false)
      rescue StandardError => e
        warn "Error: Failed to parse #{config_file} for macOS TCC check: #{e.message}"
        exit 1
      end
      exit 0 if parsed.nil?
      unless parsed.is_a?(Hash)
        warn "Error: #{config_file} root must be a YAML mapping."
        exit 1
      end

      collections = parsed["collections"]
      exit 0 if collections.nil?
      unless collections.is_a?(Hash)
        warn "Error: 'collections' in #{config_file} must be a YAML mapping."
        exit 1
      end

      home_norm = File.expand_path(home_env)
      home_roots = [home_norm]
      begin
        real_home = File.realpath(home_norm)
        home_roots << real_home unless home_roots.include?(real_home)
      rescue StandardError
        # ignore
      end

      protected_lower = []
      home_roots.each do |h|
        base = h == "/" ? "" : h.sub(%r{/+\z}, "")
        %w[Documents Desktop Downloads].each do |folder|
          protected_lower << "#{base}/#{folder}".downcase
        end
      end

      hits = []
      collections.each do |name, col|
        next unless col.is_a?(Hash) && col["path"].is_a?(String)
        orig = col["path"].strip
        next if orig.empty?
        expanded = if orig == "~"
          home_norm
        elsif orig.start_with?("~/")
          File.expand_path(orig[2..], home_norm)
        else
          File.expand_path(orig)
        end
        candidates = [expanded]
        begin
          if File.exist?(expanded)
            real = File.realpath(expanded)
            candidates << real unless candidates.include?(real)
          end
        rescue StandardError
          # ignore
        end
        matched = candidates.any? do |cand|
          lower = cand.sub(%r{/+\z}, "").downcase
          protected_lower.any? do |prot|
            lower.empty? || lower == prot || lower.start_with?("#{prot}/") || prot.start_with?("#{lower}/")
          end
        end
        hits << "  - #{name}: #{orig}" if matched
      end

      unless hits.empty?
        puts hits.join("\n")
        exit 3
      end
      RUBY
      }

      # ── RAM Auto-Sizing & LaunchAgents ──────────────────────────────────────
      detect_embed_parallelism() {
        local sysctl_bin="" mem_bytes="" mem_gib=0
        sysctl_bin="$(find_cmd sysctl /usr/sbin/sysctl || true)"
        if [[ -n "${sysctl_bin}" ]]
        then
          mem_bytes="$("${sysctl_bin}" -n hw.memsize 2>/dev/null || true)"
        fi
        if [[ ! "${mem_bytes}" =~ ${POS_INT_RE} ]]
        then
          echo "1"
          return 0
        fi
        mem_gib=$((mem_bytes / 1073741824))
        if [[ "${mem_gib}" -lt 24 ]]
        then
          echo "1"
        elif [[ "${mem_gib}" -le 48 ]]
        then
          echo "2"
        else
          echo "3"
        fi
      }

      write_validated_plist() {
        local plutil_bin="$1"
        local dest_plist="$2"
        local content="$3"
        local dir=""
        dir="$(dirname "${dest_plist}")"
        mkdir -p "${dir}"

        local tmp_plist=""
        tmp_plist="$(mktemp "${dir}/.$(basename "${dest_plist}").XXXXXX")"
        printf '%s\n' "${content}" >"${tmp_plist}"

        if ! "${plutil_bin}" -lint "${tmp_plist}" >/dev/null
        then
          echo "Error: plutil -lint failed for generated plist ${dest_plist}" >&2
          "${plutil_bin}" -lint "${tmp_plist}" >&2 || true
          rm -f -- "${tmp_plist}"
          return 1
        fi

        chmod 0644 "${tmp_plist}"
        mv "${tmp_plist}" "${dest_plist}"
      }

      install_launchagents() {
        local port="$1"
        local refresh_interval="$2"
        local parallelism="$3"
        local skip_refresh="$4"
        local no_load="$5"
        local allow_tcc_paths="$6"
        local dry_run="$7"

        local os_name=""
        os_name="$(uname -s)"
        if [[ "${os_name}" != "Darwin" ]]
        then
          echo "qmd-setup: LaunchAgents are macOS-only (detected ${os_name}); skipping LaunchAgent installation."
          echo "Run QMD's loopback HTTP MCP server directly or via a user systemd service:"
          echo "  env -u CI ${QMD_BIN} mcp --http --host 127.0.0.1 --port ${port}"
          return 0
        fi

        local config_dir=""
        config_dir="$(qmd_config_dir)"
        local config_file="${config_dir}/index.yml"

        # macOS TCC guard runs before writing any plist unless --skip-refresh or --allow-tcc-paths is given.
        if [[ "${skip_refresh}" -eq 0 ]] && [[ "${allow_tcc_paths}" -eq 0 ]]
        then
          local tcc_hits="" tcc_rc=0
          tcc_hits="$(check_tcc_paths "${config_file}")" || tcc_rc=$?
          if [[ "${tcc_rc}" -eq 3 ]]
          then
            cat >&2 <<EOF
      Error: Refusing to install ${REFRESH_LABEL} because ${config_file} contains macOS TCC-protected collection path(s):
      ${tcc_hits}

      macOS TCC blocks background launchd agents accessing ~/Documents, ~/Desktop, or ~/Downloads,
      which causes unattended \`qmd update\` runs to hang indefinitely (qmd update scans all collections).

      To proceed, choose one:
        1. Remove or relocate those collections outside ~/Documents, ~/Desktop, and ~/Downloads.
        2. Re-run with --skip-refresh to install only ${MCP_LABEL} (manual refresh).
        3. Re-run with --allow-tcc-paths only if Full Disk Access / TCC consent is explicitly granted.
      EOF
            return 1
          elif [[ "${tcc_rc}" -ne 0 ]]
          then
            return "${tcc_rc}"
          fi
        fi

        local xdg_config="${XDG_CONFIG_HOME:-${HOME}/.config}"
        local xdg_cache="${XDG_CACHE_HOME:-${HOME}/.cache}"
        local xdg_data="${XDG_DATA_HOME:-${HOME}/.local/share}"
        local xdg_state="${XDG_STATE_HOME:-${HOME}/.local/state}"
        local state_dir="${xdg_state}/qmd"
        local agents_dir="${HOME}/Library/LaunchAgents"
        local mcp_plist="${agents_dir}/${MCP_LABEL}.plist"
        local refresh_plist="${agents_dir}/${REFRESH_LABEL}.plist"
        local launch_path="${QMD_HOMEBREW_BIN}:${HOME}/.local/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin"

        if [[ "${dry_run}" -eq 1 ]]
        then
          echo "[dry-run] Would install macOS LaunchAgents (port=${port}, parallelism=${parallelism}, refresh_interval=${refresh_interval}s, no_load=${no_load}):"
          echo "[dry-run]   logs:  ${state_dir}"
          echo "[dry-run]   plist: ${mcp_plist}"
          if [[ "${skip_refresh}" -eq 0 ]]
          then
            echo "[dry-run]   plist: ${refresh_plist}"
          else
            echo "[dry-run]   skip:  ${refresh_plist} (--skip-refresh)"
          fi
          return 0
        fi

        local plutil_bin=""
        plutil_bin="$(find_cmd plutil /usr/bin/plutil || true)"
        if [[ -z "${plutil_bin}" ]]
        then
          echo "Error: plutil not found; cannot validate generated LaunchAgent plists." >&2
          return 1
        fi

        local launchctl_bin=""
        if [[ "${no_load}" -eq 0 ]]
        then
          launchctl_bin="$(find_cmd launchctl /bin/launchctl || true)"
          if [[ -z "${launchctl_bin}" ]]
          then
            echo "Error: launchctl not found; pass --no-load to generate plists without loading." >&2
            return 1
          fi
        fi

        mkdir -p "${state_dir}" "${agents_dir}"

        local x_qmd_bin="" x_home="" x_path="" x_cfg="" x_cache="" x_data="" x_state="" x_state_dir=""
        local qmd_config_dir_xml=""
        x_qmd_bin="$(xml_escape "${QMD_BIN}")"
        x_home="$(xml_escape "${HOME}")"
        x_path="$(xml_escape "${launch_path}")"
        x_cfg="$(xml_escape "${xdg_config}")"
        x_cache="$(xml_escape "${xdg_cache}")"
        x_data="$(xml_escape "${xdg_data}")"
        x_state="$(xml_escape "${xdg_state}")"
        x_state_dir="$(xml_escape "${state_dir}")"
        if [[ -n "${QMD_CONFIG_DIR:-}" ]]
        then
          local x_qmd_config_dir=""
          x_qmd_config_dir="$(xml_escape "${QMD_CONFIG_DIR}")"
          qmd_config_dir_xml="$(printf '\n        <key>QMD_CONFIG_DIR</key>\n        <string>%s</string>' "${x_qmd_config_dir}")"
        fi

        local mcp_xml=""
        mcp_xml="$(
          cat <<EOF
      <?xml version="1.0" encoding="UTF-8"?>
      <!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
      <plist version="1.0">
      <dict>
          <key>Label</key>
          <string>${MCP_LABEL}</string>

          <key>ProgramArguments</key>
          <array>
              <string>/usr/bin/env</string>
              <string>-u</string>
              <string>CI</string>
              <string>-u</string>
              <string>QMD_METAL_KEEP_RESIDENCY</string>
              <string>${x_qmd_bin}</string>
              <string>mcp</string>
              <string>--http</string>
              <string>--host</string>
              <string>127.0.0.1</string>
              <string>--port</string>
              <string>${port}</string>
          </array>

          <key>RunAtLoad</key>
          <true/>
          <key>KeepAlive</key>
          <dict>
              <key>SuccessfulExit</key>
              <false/>
          </dict>
          <key>ThrottleInterval</key>
          <integer>10</integer>
          <key>ExitTimeOut</key>
          <integer>15</integer>
          <key>ProcessType</key>
          <string>Background</string>

          <key>StandardOutPath</key>
          <string>${x_state_dir}/mcp.out.log</string>
          <key>StandardErrorPath</key>
          <string>${x_state_dir}/mcp.err.log</string>

          <key>EnvironmentVariables</key>
          <dict>
              <key>HOME</key>
              <string>${x_home}</string>
              <key>PATH</key>
              <string>${x_path}</string>
              <key>XDG_CONFIG_HOME</key>
              <string>${x_cfg}</string>${qmd_config_dir_xml}
              <key>XDG_CACHE_HOME</key>
              <string>${x_cache}</string>
              <key>XDG_DATA_HOME</key>
              <string>${x_data}</string>
              <key>XDG_STATE_HOME</key>
              <string>${x_state}</string>
              <key>QMD_LLAMA_GPU</key>
              <string>metal</string>
              <key>QMD_EMBED_PARALLELISM</key>
              <string>${parallelism}</string>
              <key>QMD_EMBED_CONTEXT_SIZE</key>
              <string>2048</string>
              <key>QMD_RERANK_CONTEXT_SIZE</key>
              <string>4096</string>
              <key>QMD_EXPAND_CONTEXT_SIZE</key>
              <string>2048</string>
              <key>QMD_SQLITE_BUSY_TIMEOUT</key>
              <string>120000</string>
              <key>GGML_METAL_NO_RESIDENCY</key>
              <string>1</string>
              <key>QMD_HOST</key>
              <string>127.0.0.1</string>
          </dict>
      </dict>
      </plist>
      EOF
        )"

        write_validated_plist "${plutil_bin}" "${mcp_plist}" "${mcp_xml}"
        echo "==> Installed and validated ${mcp_plist} (127.0.0.1:${port}, parallelism=${parallelism})"

        if [[ "${skip_refresh}" -eq 0 ]]
        then
          local sq_qmd_bin="" refresh_cmd="" x_refresh_cmd=""
          sq_qmd_bin="$(sh_single_quote "${QMD_BIN}")"
          refresh_cmd="unset CI QMD_METAL_KEEP_RESIDENCY; ${sq_qmd_bin} update && ${sq_qmd_bin} embed --chunk-strategy auto"
          x_refresh_cmd="$(xml_escape "${refresh_cmd}")"

          local refresh_xml=""
          refresh_xml="$(
            cat <<EOF
      <?xml version="1.0" encoding="UTF-8"?>
      <!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
      <plist version="1.0">
      <dict>
          <key>Label</key>
          <string>${REFRESH_LABEL}</string>

          <key>ProgramArguments</key>
          <array>
              <string>/bin/bash</string>
              <string>-euo</string>
              <string>pipefail</string>
              <string>-c</string>
              <string>${x_refresh_cmd}</string>
          </array>

          <key>StartInterval</key>
          <integer>${refresh_interval}</integer>
          <key>RunAtLoad</key>
          <false/>
          <key>ProcessType</key>
          <string>Background</string>
          <key>LowPriorityIO</key>
          <true/>
          <key>Nice</key>
          <integer>10</integer>

          <key>StandardOutPath</key>
          <string>${x_state_dir}/refresh.out.log</string>
          <key>StandardErrorPath</key>
          <string>${x_state_dir}/refresh.err.log</string>

          <key>EnvironmentVariables</key>
          <dict>
              <key>HOME</key>
              <string>${x_home}</string>
              <key>PATH</key>
              <string>${x_path}</string>
              <key>XDG_CONFIG_HOME</key>
              <string>${x_cfg}</string>${qmd_config_dir_xml}
              <key>XDG_CACHE_HOME</key>
              <string>${x_cache}</string>
              <key>XDG_DATA_HOME</key>
              <string>${x_data}</string>
              <key>XDG_STATE_HOME</key>
              <string>${x_state}</string>
              <key>QMD_LLAMA_GPU</key>
              <string>metal</string>
              <key>QMD_EMBED_PARALLELISM</key>
              <string>${parallelism}</string>
              <key>QMD_EMBED_CONTEXT_SIZE</key>
              <string>2048</string>
              <key>QMD_SQLITE_BUSY_TIMEOUT</key>
              <string>120000</string>
              <key>GGML_METAL_NO_RESIDENCY</key>
              <string>1</string>
          </dict>
      </dict>
      </plist>
      EOF
          )"

          write_validated_plist "${plutil_bin}" "${refresh_plist}" "${refresh_xml}"
          echo "==> Installed and validated ${refresh_plist} (interval=${refresh_interval}s)"
        fi

        if [[ "${no_load}" -eq 1 ]]
        then
          echo "Note: --no-load passed; skipped launchctl bootstrap."
          return 0
        fi

        local uid=""
        uid="$(id -u)"
        "${launchctl_bin}" bootout "gui/${uid}/${MCP_LABEL}" 2>/dev/null || true
        "${launchctl_bin}" bootstrap "gui/${uid}" "${mcp_plist}"
        echo "==> Bootstrapped gui/${uid}/${MCP_LABEL}"

        if [[ "${skip_refresh}" -eq 0 ]]
        then
          "${launchctl_bin}" bootout "gui/${uid}/${REFRESH_LABEL}" 2>/dev/null || true
          "${launchctl_bin}" bootstrap "gui/${uid}" "${refresh_plist}"
          echo "==> Bootstrapped gui/${uid}/${REFRESH_LABEL}"
        fi
      }

      uninstall_launchagents() {
        local no_load="$1"
        local dry_run="$2"

        local os_name=""
        os_name="$(uname -s)"
        if [[ "${os_name}" != "Darwin" ]]
        then
          echo "qmd-setup: LaunchAgents are macOS-only (detected ${os_name}); nothing to uninstall."
          return 0
        fi

        local agents_dir="${HOME}/Library/LaunchAgents"
        local mcp_plist="${agents_dir}/${MCP_LABEL}.plist"
        local refresh_plist="${agents_dir}/${REFRESH_LABEL}.plist"

        if [[ "${dry_run}" -eq 1 ]]
        then
          echo "[dry-run] Would unload and remove:"
          echo "[dry-run]   ${mcp_plist}"
          echo "[dry-run]   ${refresh_plist}"
          return 0
        fi

        if [[ "${no_load}" -eq 0 ]]
        then
          local launchctl_bin=""
          launchctl_bin="$(find_cmd launchctl /bin/launchctl || true)"
          if [[ -n "${launchctl_bin}" ]]
          then
            local uid=""
            uid="$(id -u)"
            "${launchctl_bin}" bootout "gui/${uid}/${MCP_LABEL}" 2>/dev/null || true
            "${launchctl_bin}" bootout "gui/${uid}/${REFRESH_LABEL}" 2>/dev/null || true
          fi
        fi

        local removed=0 plist=""
        for plist in "${mcp_plist}" "${refresh_plist}"
        do
          if [[ -e "${plist}" || -L "${plist}" ]]
          then
            rm -f -- "${plist}"
            echo "==> Removed ${plist}"
            removed=$((removed + 1))
          fi
        done

        if [[ "${removed}" -eq 0 ]]
        then
          echo "No QMD LaunchAgent plists found in ${agents_dir}."
        fi
      }

      print_mcp_snippets() {
        local port="$1"
        cat <<EOF
      # Shared loopback HTTP MCP server (recommended with com.artagon.qmd-mcp):
      {
        "mcpServers": {
          "qmd": {
            "type": "http",
            "url": "http://127.0.0.1:${port}/mcp"
          }
        }
      }

      # Direct stdio MCP server (per-client process):
      {
        "mcpServers": {
          "qmd": {
            "command": "${QMD_BIN}",
            "args": ["mcp"]
          }
        }
      }
      EOF
      }

      # ── Parse CLI Arguments ─────────────────────────────────────────────────
      if [[ $# -eq 0 ]]
      then
        usage
        exit 0
      fi

      model_profile=""
      want_pull=0
      want_install_skills=0
      want_install_launchagents=0
      want_uninstall_launchagents=0
      want_print_mcp=0
      want_doctor=0
      action_list=0

      want_claude=0
      want_codex=0
      want_agy=0
      want_kimi=0
      want_grok=0
      want_copilot=0
      want_opencode=0
      want_gemini=0
      want_qwen=0
      want_shared=0
      want_all=0
      explicit_skill_target=0

      port="8181"
      refresh_interval="1800"
      parallelism=""
      skip_refresh=0
      no_load=0
      allow_tcc_paths=0
      dry_run=0

      while [[ $# -gt 0 ]]
      do
        case "$1" in
          --model-profile)
            if [[ $# -lt 2 ]]
            then
              echo "Error: Missing argument for --model-profile (expected default or qwen3)" >&2
              exit 2
            fi
            model_profile="$2"
            shift
            ;;
          --model-profile=*)
            model_profile="${1#--model-profile=}"
            ;;
          --pull) want_pull=1 ;;
          --install-skills) want_install_skills=1 ;;
          --install-launchagents) want_install_launchagents=1 ;;
          --uninstall-launchagents) want_uninstall_launchagents=1 ;;
          --skip-refresh) skip_refresh=1 ;;
          --no-load) no_load=1 ;;
          --allow-tcc-paths) allow_tcc_paths=1 ;;
          --port)
            if [[ $# -lt 2 ]]
            then
              echo "Error: Missing argument for --port" >&2
              exit 2
            fi
            port="$2"
            shift
            ;;
          --port=*)
            port="${1#--port=}"
            ;;
          --refresh-interval)
            if [[ $# -lt 2 ]]
            then
              echo "Error: Missing argument for --refresh-interval" >&2
              exit 2
            fi
            refresh_interval="$2"
            shift
            ;;
          --refresh-interval=*)
            refresh_interval="${1#--refresh-interval=}"
            ;;
          --parallelism)
            if [[ $# -lt 2 ]]
            then
              echo "Error: Missing argument for --parallelism" >&2
              exit 2
            fi
            parallelism="$2"
            shift
            ;;
          --parallelism=*)
            parallelism="${1#--parallelism=}"
            ;;
          --print-mcp) want_print_mcp=1 ;;
          --doctor) want_doctor=1 ;;
          --dry-run) dry_run=1 ;;
          --claude)
            want_claude=1
            explicit_skill_target=1
            ;;
          --codex)
            want_codex=1
            explicit_skill_target=1
            ;;
          --agy)
            want_agy=1
            explicit_skill_target=1
            ;;
          --kimi)
            want_kimi=1
            explicit_skill_target=1
            ;;
          --grok)
            want_grok=1
            explicit_skill_target=1
            ;;
          --copilot)
            want_copilot=1
            explicit_skill_target=1
            ;;
          --opencode)
            want_opencode=1
            explicit_skill_target=1
            ;;
          --gemini)
            want_gemini=1
            explicit_skill_target=1
            ;;
          --qwen)
            want_qwen=1
            explicit_skill_target=1
            ;;
          --shared)
            want_shared=1
            explicit_skill_target=1
            ;;
          --all) want_all=1 ;;
          --list) action_list=1 ;;
          -h | --help)
            usage
            exit 0
            ;;
          --)
            shift
            if [[ $# -gt 0 ]]
            then
              echo "Error: Unexpected positional argument: $1" >&2
              usage >&2
              exit 2
            fi
            break
            ;;
          *)
            echo "Error: Unknown option: $1" >&2
            usage >&2
            exit 2
            ;;
        esac
        shift
      done

      # Validate numeric and enum arguments strictly before doing any work.
      if [[ -n "${model_profile}" ]]
      then
        case "${model_profile}" in
          default | qwen3) ;;
          *)
            echo "Error: Invalid --model-profile '${model_profile}' (expected default or qwen3)" >&2
            exit 2
            ;;
        esac
      fi

      validate_uint_range "--port" "${port}" 1024 65535
      validate_uint_range "--refresh-interval" "${refresh_interval}" 60 2147483647
      if [[ -n "${parallelism}" ]]
      then
        validate_uint_range "--parallelism" "${parallelism}" 1 8
      fi

      if [[ "${want_install_launchagents}" -eq 1 ]] && [[ "${want_uninstall_launchagents}" -eq 1 ]]
      then
        echo "Error: --install-launchagents and --uninstall-launchagents are mutually exclusive." >&2
        exit 2
      fi

      if [[ "${want_install_skills}" -eq 0 ]] && [[ "${action_list}" -eq 0 ]] &&
         { [[ "${explicit_skill_target}" -eq 1 ]] || [[ "${want_all}" -eq 1 ]]; }
      then
        echo "Error: Agent CLI flags (--claude, --codex, --all, etc.) require --install-skills." >&2
        exit 2
      fi

      if [[ -z "${model_profile}" ]] && [[ "${want_pull}" -eq 0 ]] &&
         [[ "${want_install_skills}" -eq 0 ]] && [[ "${want_install_launchagents}" -eq 0 ]] &&
         [[ "${want_uninstall_launchagents}" -eq 0 ]] && [[ "${want_print_mcp}" -eq 0 ]] &&
         [[ "${want_doctor}" -eq 0 ]] && [[ "${action_list}" -eq 0 ]]
      then
        echo "Error: No action specified." >&2
        usage >&2
        exit 2
      fi

      # ── Execute Requested Actions ───────────────────────────────────────────
      if [[ "${action_list}" -eq 1 ]]
      then
        list_agent_clis
        if [[ -z "${model_profile}" ]] && [[ "${want_pull}" -eq 0 ]] &&
           [[ "${want_install_launchagents}" -eq 0 ]] && [[ "${want_uninstall_launchagents}" -eq 0 ]] &&
           [[ "${want_print_mcp}" -eq 0 ]] && [[ "${want_doctor}" -eq 0 ]]
        then
          exit 0
        fi
        want_install_skills=0
      fi

      if [[ -n "${model_profile}" ]]
      then
        update_model_profile "${model_profile}" "${dry_run}"
      fi

      if [[ "${want_pull}" -eq 1 ]]
      then
        if [[ "${dry_run}" -eq 1 ]]
        then
          echo "[dry-run] env -u CI -u QMD_METAL_KEEP_RESIDENCY ${QMD_BIN} pull"
        else
          if [[ ! -x "${QMD_BIN}" ]]
          then
            echo "Error: qmd executable not found at ${QMD_BIN}" >&2
            exit 1
          fi
          env -u CI -u QMD_METAL_KEEP_RESIDENCY "${QMD_BIN}" pull
        fi
      fi

      if [[ "${want_install_skills}" -eq 1 ]]
      then
        if [[ "${explicit_skill_target}" -eq 0 ]] || [[ "${want_all}" -eq 1 ]]
        then
          detect_claude && want_claude=1
          detect_codex && want_codex=1
          detect_agy && want_agy=1
          detect_kimi && want_kimi=1
          detect_grok && want_grok=1
          detect_copilot && want_copilot=1
          detect_opencode && want_opencode=1
          detect_gemini && want_gemini=1
          detect_qwen && want_qwen=1

          if [[ "${want_claude}" -eq 0 ]] && [[ "${want_codex}" -eq 0 ]] && [[ "${want_agy}" -eq 0 ]] &&
             [[ "${want_kimi}" -eq 0 ]] && [[ "${want_grok}" -eq 0 ]] && [[ "${want_copilot}" -eq 0 ]] &&
             [[ "${want_opencode}" -eq 0 ]] && [[ "${want_gemini}" -eq 0 ]] && [[ "${want_qwen}" -eq 0 ]]
          then
            echo "No specific agent CLI detected on host. Defaulting to shared ~/.agents/skills..."
            want_shared=1
          fi
        fi

        installed_count=0
        if [[ "${want_claude}" -eq 1 ]]
        then
          install_qmd_skills_to_dest "Claude Code" "${HOME}/.claude/skills" "${dry_run}"
          installed_count=$((installed_count + 1))
        fi
        if [[ "${want_codex}" -eq 1 ]]
        then
          install_qmd_skills_to_dest "OpenAI Codex" "${AGENTS_HOME:-${HOME}/.agents}/skills" "${dry_run}"
          installed_count=$((installed_count + 1))
        fi
        if [[ "${want_agy}" -eq 1 ]]
        then
          install_qmd_skills_to_dest "Google Antigravity" "${AGY_SKILLS_DIR:-${HOME}/.gemini/antigravity-cli/skills}" "${dry_run}"
          installed_count=$((installed_count + 1))
        fi
        if [[ "${want_kimi}" -eq 1 ]]
        then
          install_qmd_skills_to_dest "Kimi Code" "${KIMI_CODE_HOME:-${HOME}/.kimi-code}/skills" "${dry_run}"
          installed_count=$((installed_count + 1))
        fi
        if [[ "${want_grok}" -eq 1 ]]
        then
          install_qmd_skills_to_dest "Grok" "${GROK_HOME:-${HOME}/.grok}/skills" "${dry_run}"
          installed_count=$((installed_count + 1))
        fi
        if [[ "${want_copilot}" -eq 1 ]]
        then
          install_qmd_skills_to_dest "GitHub Copilot" "${COPILOT_HOME:-${HOME}/.copilot}/skills" "${dry_run}"
          installed_count=$((installed_count + 1))
        fi
        if [[ "${want_opencode}" -eq 1 ]]
        then
          install_qmd_skills_to_dest "OpenCode" "${OPENCODE_SKILLS_DIR:-${XDG_CONFIG_HOME:-${HOME}/.config}/opencode/skills}" "${dry_run}"
          installed_count=$((installed_count + 1))
        fi
        if [[ "${want_gemini}" -eq 1 ]]
        then
          install_qmd_skills_to_dest "Gemini CLI" "${GEMINI_SKILLS_DIR:-${GEMINI_HOME:-${HOME}/.gemini}/skills}" "${dry_run}"
          installed_count=$((installed_count + 1))
        fi
        if [[ "${want_qwen}" -eq 1 ]]
        then
          install_qmd_skills_to_dest "Qwen Code" "${QWEN_HOME:-${HOME}/.qwen}/skills" "${dry_run}"
          installed_count=$((installed_count + 1))
        fi
        if [[ "${want_shared}" -eq 1 ]]
        then
          install_qmd_skills_to_dest "Cross-Agent shared root" "${AGENTS_HOME:-${HOME}/.agents}/skills" "${dry_run}"
          installed_count=$((installed_count + 1))
        fi

        if [[ "${dry_run}" -eq 1 ]]
        then
          echo "[dry-run] Would install QMD skills for ${installed_count} agent target(s)."
        else
          echo "QMD skill installation complete for ${installed_count} agent target(s)."
        fi
      fi

      if [[ "${want_uninstall_launchagents}" -eq 1 ]]
      then
        uninstall_launchagents "${no_load}" "${dry_run}"
      fi

      if [[ "${want_install_launchagents}" -eq 1 ]]
      then
        resolved_parallelism="${parallelism}"
        if [[ -z "${resolved_parallelism}" ]]
        then
          resolved_parallelism="$(detect_embed_parallelism)"
        fi
        install_launchagents "${port}" "${refresh_interval}" "${resolved_parallelism}" "${skip_refresh}" "${no_load}" "${allow_tcc_paths}" "${dry_run}"
      fi

      if [[ "${want_print_mcp}" -eq 1 ]]
      then
        print_mcp_snippets "${port}"
      fi

      if [[ "${want_doctor}" -eq 1 ]]
      then
        if [[ "${dry_run}" -eq 1 ]]
        then
          echo "[dry-run] env -u CI -u QMD_METAL_KEEP_RESIDENCY ${QMD_BIN} doctor"
        else
          if [[ ! -x "${QMD_BIN}" ]]
          then
            echo "Error: qmd executable not found at ${QMD_BIN}" >&2
            exit 1
          fi
          env -u CI -u QMD_METAL_KEEP_RESIDENCY "${QMD_BIN}" doctor
        fi
      fi
    SH

    (bin/"qmd-setup").write("#{qmd_setup_header}\n#{qmd_setup_body}")
    chmod 0755, bin/"qmd-setup"
  end

  def caveats
    <<~EOS
      Homebrew manages this installation; upgrade with:
        brew upgrade artagon/aitools/qmd

      Opt-in setup helper (model profiles, model download, skills, macOS LaunchAgents, diagnostics):
        #{opt_bin}/qmd-setup --help
        #{opt_bin}/qmd-setup --model-profile qwen3 --pull --install-launchagents --install-skills --doctor
        #{opt_bin}/qmd-setup --print-mcp

      Register #{opt_bin}/qmd as a local stdio MCP server:
        #{opt_bin}/qmd mcp

      Or start the loopback HTTP MCP server (`127.0.0.1:8181` by default):
        #{opt_bin}/qmd mcp --http

      Bundled agent skills, OpenAPM package, and passive multi-agent plugin
      (including read-only research/troubleshooting agents) are staged at:
        #{opt_pkgshare}/skills
        #{opt_pkgshare}/apm/#{name}
        #{opt_pkgshare}/plugins/artagon-qmd
      Install skills into coding-agent CLIs via `#{opt_bin}/qmd-setup --install-skills`,
      `aitools-skills sync --tap artagon/aitools --formula qmd`, or the tap installer
      (`scripts/install-agent-skills.sh --tool qmd --all`).
      If upgrading from an older revision, re-run `#{opt_bin}/qmd-setup --install-skills`
      to replace legacy `qmd` skill symlinks with `qmd-{search,setup,troubleshoot}`.

      First `qmd pull`, `qmd embed`, or `qmd query` downloads local GGUF models into ~/.cache/qmd.
      Installing or upgrading artagon/aitools/qmd modifies zero user dotfiles, agent configs, or LaunchAgents.
    EOS
  end

  test do
    ENV["HOME"] = testpath.to_s
    ENV["XDG_CACHE_HOME"] = (testpath/".cache").to_s
    ENV["XDG_CONFIG_HOME"] = (testpath/".config").to_s
    ENV["XDG_DATA_HOME"] = (testpath/".local/share").to_s
    ENV["XDG_STATE_HOME"] = (testpath/".local/state").to_s
    ENV.delete("QMD_CONFIG_DIR")
    ENV.delete("QMD_PKGSHARE")
    ENV.delete("QMD_SKILLS_DIR")
    ENV.delete("CODEX_HOME")
    ENV.delete("AGY_SKILLS_DIR")
    ENV["AGENTS_HOME"] = (testpath/".agents").to_s

    assert_match version.to_s, shell_output("#{bin}/qmd --version")

    (testpath/"notes/architecture.md").write <<~MD
      # Provenance Architecture

      Homebrew bottles are verified with SLSA v1 attestations and Sigstore bundles.
    MD

    system bin/"qmd", "collection", "add", testpath/"notes", "--name", "notes"
    search_json = JSON.parse(shell_output("#{bin}/qmd search 'Sigstore' --json"))
    assert_operator search_json.length, :>=, 1

    requests = <<~JSON
      {"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2025-06-18","capabilities":{},"clientInfo":{"name":"brew","version":"1"}}}
      {"jsonrpc":"2.0","method":"notifications/initialized"}
      {"jsonrpc":"2.0","id":2,"method":"tools/list"}
    JSON
    mcp_out = pipe_output("#{bin}/qmd mcp", requests, 0)
    assert_match '"query"', mcp_out

    assert_match "Choosing an embedding profile on an M2 Pro", shell_output("#{bin}/qmd skill show")
    %w[qmd-search qmd-setup qmd-troubleshoot].each do |skill_name|
      assert_path_exists pkgshare/"skills"/skill_name/"SKILL.md"
      assert_path_exists pkgshare/"apm/#{name}/skills"/skill_name/"SKILL.md"
    end
    assert_predicate pkgshare/"skills/qmd-setup/scripts/qmd-doctor.sh", :executable?
    assert_match "`qmd-search`, `qmd-setup`, and `qmd-troubleshoot`",
                 (pkgshare/"skills/qmd-setup/references/install-harnesses.md").read
    apm_yml = pkgshare/"apm/#{name}/apm.yml"
    assert_path_exists apm_yml
    assert_match "license: MIT", apm_yml.read
    refute_match(/^targets:/, apm_yml.read)
    refute_path_exists pkgshare/"apm/#{name}/apm.lock.yaml"
    assert_path_exists pkgshare/"apm/#{name}/skills"
    refute_predicate pkgshare/"apm/#{name}/skills", :symlink?
    assert_empty (pkgshare/"apm/#{name}").glob("**/*", File::FNM_DOTMATCH).select(&:symlink?)
    assert_path_exists pkgshare/"plugins/artagon-qmd/.claude-plugin/plugin.json"
    assert_path_exists pkgshare/"plugins/artagon-qmd/agents/qmd-researcher.md"
    assert_path_exists pkgshare/"plugins/artagon-qmd/agents/qmd-troubleshooter.md"

    assert_predicate bin/"qmd-setup", :executable?
    assert_match "Usage:", shell_output("#{bin}/qmd-setup --help")
    assert_match "http://127.0.0.1:8199/mcp", shell_output("#{bin}/qmd-setup --print-mcp --port 8199")

    # --model-profile updates models: while preserving existing collections.
    system bin/"qmd-setup", "--model-profile", "qwen3"
    index_yml = (testpath/".config/qmd/index.yml").read
    assert_match "Qwen3-Embedding-0.6B-Q8_0.gguf", index_yml
    assert_match "notes", index_yml
    assert_match "notes", shell_output("#{bin}/qmd collection list")

    # --install-skills installs manifest-tracked symlinks for Claude without touching other configs.
    system bin/"qmd-setup", "--install-skills", "--claude"
    %w[qmd-search qmd-setup qmd-troubleshoot].each do |skill_name|
      claude_skill = testpath/".claude/skills"/skill_name
      assert_predicate claude_skill, :symlink?
      assert_path_exists claude_skill/"SKILL.md"
    end
    assert_path_exists testpath/".claude/skills/.qmd-manifest-v1"
    refute_path_exists testpath/".claude/settings.json"

    if OS.mac?
      system bin/"qmd-setup", "--install-launchagents", "--no-load",
             "--port", "8199", "--refresh-interval", "900", "--parallelism", "2"
      mcp_plist = testpath/"Library/LaunchAgents/com.artagon.qmd-mcp.plist"
      refresh_plist = testpath/"Library/LaunchAgents/com.artagon.qmd-refresh.plist"
      assert_path_exists mcp_plist
      assert_path_exists refresh_plist
      system "/usr/bin/plutil", "-lint", mcp_plist
      system "/usr/bin/plutil", "-lint", refresh_plist
      assert_match "127.0.0.1", mcp_plist.read
      assert_match "8199", mcp_plist.read
      assert_match "GGML_METAL_NO_RESIDENCY", mcp_plist.read
      assert_match "900", refresh_plist.read

      # macOS TCC guard must reject ~/Documents before installing com.artagon.qmd-refresh.
      rm refresh_plist
      (testpath/"Documents/private.md").write "# Private\n"
      system bin/"qmd", "collection", "add", testpath/"Documents", "--name", "docs"
      tcc_err = shell_output("#{bin}/qmd-setup --install-launchagents --no-load 2>&1", 1)
      assert_match(/TCC/i, tcc_err)
      assert_match "Documents", tcc_err
      refute_path_exists refresh_plist

      # --skip-refresh succeeds even when ~/Documents is configured.
      system bin/"qmd-setup", "--install-launchagents", "--no-load", "--skip-refresh"
      assert_path_exists mcp_plist
      refute_path_exists refresh_plist
    else
      linux_out = shell_output("#{bin}/qmd-setup --install-launchagents --no-load")
      assert_match "macOS-only", linux_out
      refute_path_exists testpath/"Library/LaunchAgents/com.artagon.qmd-mcp.plist"
    end
  end
end
