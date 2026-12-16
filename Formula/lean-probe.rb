class LeanProbe < Formula
  desc "Fast Lean 4 proof feedback CLI and warm-REPL stdio MCP server"
  homepage "https://github.com/epfl-lara/LeanProbe"
  url "https://github.com/epfl-lara/LeanProbe/archive/refs/tags/v0.4.0.tar.gz"
  sha256 "bf8872fe44a261349df1557e544960dbd131e2144e0cccd6b2a6ef27ab4e41bc"
  license "MIT"
  head "https://github.com/epfl-lara/LeanProbe.git", branch: "main"

  livecheck do
    url :stable
    strategy :github_latest
  end

  bottle do
    root_url "https://github.com/artagon/homebrew-aitools/releases/download/lean-probe-0.4.0"
    sha256 cellar: :any_skip_relocation, arm64_tahoe:  "cf471efd2d72eb37b196bbedbf54ef84c0354eb5dd4bc19603d12b5e4f52f001"
    sha256 cellar: :any_skip_relocation, arm64_linux:  "9108ede46cac77591e4bdd6402a1e31a0811b556fb13e7127b8f663ad58d6b39"
    sha256 cellar: :any_skip_relocation, x86_64_linux: "35d1bf2c526db095c5095b5d3a4359f0c2189ad841c3ec98a242b7acf8f09f40"
  end

  depends_on "uv" => :build

  on_linux do
    depends_on "python@3.13"
  end

  preserve_rpath

  def install
    # Fail closed offline when no pre-staged local Lean REPL is present, instead of
    # letting LeanInteract git-clone augustepoiroux/repl into the read-only Cellar.
    # Operators may opt in explicitly via LEAN_PROBE_ALLOW_REPL_DOWNLOAD=1 (cached in
    # LEAN_INTERACT_CACHE_DIR or XDG_CACHE_HOME/lean-interact).
    inreplace "src/lean_probe/sessions.py" do |s|
      s.gsub! "import time\n", "import os\nimport time\n"
      s.gsub!(
        <<~PY.gsub(/^/, "        "),
          kwargs: dict[str, Any] = {"lake_path": str(lake_path), "verbose": verbose}
          if project_root is not None:
              kwargs["project"] = LocalProject(directory=str(project_root), auto_build=auto_build)
          if repl_dir is not None:
              kwargs.update({"local_repl_path": str(repl_dir), "build_repl": False})
          config = LeanREPLConfig(**kwargs)
        PY
        <<~PY.gsub(/^/, "        "),
          kwargs: dict[str, Any] = {"lake_path": str(lake_path), "verbose": verbose}
          if repl_dir is not None:
              kwargs.update({"local_repl_path": str(repl_dir), "build_repl": False})
          else:
              allow_download = str(os.environ.get("LEAN_PROBE_ALLOW_REPL_DOWNLOAD", "")).strip().lower() in {
                  "1",
                  "true",
                  "yes",
                  "on",
              }
              if not allow_download:
                  return (
                      None,
                      None,
                      "failed to start LeanInteract server: no pre-staged local Lean REPL found and "
                      "automatic REPL download is disabled (pass --local-repl-path / "
                      "LEAN_PROBE_LOCAL_REPL_PATH, pre-build .lake/packages/repl, or set "
                      "LEAN_PROBE_ALLOW_REPL_DOWNLOAD=1 to opt in)",
                  )
              cache_dir = os.environ.get("LEAN_INTERACT_CACHE_DIR") or str(
                  Path(os.environ.get("XDG_CACHE_HOME") or (Path.home() / ".cache")) / "lean-interact"
              )
              kwargs["cache_dir"] = cache_dir
          if project_root is not None:
              kwargs["project"] = LocalProject(directory=str(project_root), auto_build=auto_build)
          config = LeanREPLConfig(**kwargs)
        PY
      )
    end

    rm(".python-version") if File.exist?(".python-version")

    python_arg = if OS.mac?
      ENV["UV_PYTHON_PREFERENCE"] = "only-managed"
      ENV["UV_PYTHON_INSTALL_DIR"] = libexec/"python"
      "3.13"
    else
      ENV["UV_PYTHON_PREFERENCE"] = "only-system"
      (formula_opt_bin("python@3.13")/"python3.13").to_s
    end
    ENV["UV_TOOL_DIR"] = libexec/"tools"
    ENV["UV_TOOL_BIN_DIR"] = libexec/"bin"

    uv_cutoff = "2026-12-16T00:00:00Z"
    wheels_dir = buildpath/"wheels"
    system "uv", "build", "--wheel",
           "--python", python_arg,
           "--exclude-newer", uv_cutoff,
           "--no-cache",
           "--out-dir", wheels_dir,
           "."

    lean_probe_whl = wheels_dir.glob("lean_probe-*.whl").fetch(0)
    system "uv", "tool", "install", lean_probe_whl,
           "--python", python_arg,
           "--exclude-newer", uv_cutoff,
           "--no-cache"

    # Keep LeanInteract import side-effect-free (no Cellar or $HOME cache mkdir on import),
    # default its cache outside the read-only Cellar, and route its Rich logs to stderr so
    # warnings cannot corrupt MCP stdio JSON-RPC streams.
    lean_interact_utils = (libexec/"tools/lean-probe").glob("**/lean_interact/utils.py").fetch(0)
    inreplace lean_interact_utils do |s|
      s.gsub!(
        "from rich.logging import RichHandler\n",
        "from rich.console import Console\nfrom rich.logging import RichHandler\n",
      )
      s.gsub!(
        "handler = RichHandler(rich_tracebacks=True)\n",
        "handler = RichHandler(console=Console(stderr=True), rich_tracebacks=True)\n",
      )
      s.gsub!(
        'DEFAULT_CACHE_DIR = ROOT_DIR / "cache"',
        'DEFAULT_CACHE_DIR = Path(os.environ.get("LEAN_INTERACT_CACHE_DIR") ' \
        'or (Path(os.environ.get("XDG_CACHE_HOME") or (Path.home() / ".cache")) / "lean-interact"))',
      )
      s.gsub! "os.makedirs(DEFAULT_CACHE_DIR, exist_ok=True)\n", ""
    end
    system libexec/"tools/lean-probe/bin/python", "-m", "py_compile", lean_interact_utils

    # Remove buildpath wheel metadata so bottles remain relocatable.
    (libexec/"tools").glob("**/direct_url.json").each(&:unlink)
    receipt = libexec/"tools/lean-probe/uv-receipt.toml"
    rm(receipt) if receipt.exist?

    # Prune foreign-OS/CPU prebuilt libraries if pulled in by transitive dependencies.
    libexec.glob("**/{prebuilds,pydevd_attach_to_process}/**/*", File::FNM_DOTMATCH).each do |bin_file|
      next unless bin_file.file?

      ext = bin_file.extname.downcase
      next unless %w[.so .dylib .dll .exe .pdb].include?(ext)

      keep = if OS.mac?
        ext == ".dylib" && !(Hardware::CPU.arm? && bin_file.basename.to_s.include?("x86_64"))
      elsif Hardware::CPU.arm?
        ext == ".so" && bin_file.basename.to_s.match?(/aarch64|arm64/)
      else
        ext == ".so" && bin_file.basename.to_s.include?("amd64")
      end
      rm(bin_file) unless keep
    end

    # Normalize bundled wheel dylib IDs (including hidden .dylibs directories) to @rpath
    # so preserve_rpath prevents Mach-O header overflow during bottle relocation.
    if OS.mac?
      libexec.glob("**/*.dylib", File::FNM_DOTMATCH).each do |dylib|
        next if dylib.symlink? || !dylib.file?

        change_dylib_id dylib, "@rpath/#{dylib.basename}"
      end
    end

    # Stage upstream usage skill passively under pkgshare without mutating user dotfiles.
    (pkgshare/"skills/lean-probe").install "src/lean_probe/skill/SKILL.md"

    (bin/"lean-probe").write <<~SH
      #!/bin/bash
      # Target contract: macOS /bin/bash 3.2+ wrapper; local offline-first CLI and stdio MCP server.
      set -euo pipefail

      export DO_NOT_TRACK="${DO_NOT_TRACK:-1}"
      export ELAN_GITHUB_TOKEN_SOURCE="${ELAN_GITHUB_TOKEN_SOURCE:-none}"
      export FASTMCP_HOST="${FASTMCP_HOST:-127.0.0.1}"
      export LEAN_PROBE_AUTO_BUILD="${LEAN_PROBE_AUTO_BUILD:-0}"
      export LEAN_PROBE_ALLOW_REPL_DOWNLOAD="${LEAN_PROBE_ALLOW_REPL_DOWNLOAD:-0}"
      export PYTHONNOUSERSITE="${PYTHONNOUSERSITE:-1}"
      export PYTHONUTF8="${PYTHONUTF8:-1}"

      is_loopback_host() {
        case "$1" in
          127.0.0.1 | localhost | ::1 | "[::1]")
            return 0
            ;;
          *)
            return 1
            ;;
        esac
      }

      args=()
      if [[ $# -gt 0 ]]; then
        args=("$@")
      fi

      expect_val=""
      seen_subcmd=0
      for arg in ${args[@]+"${args[@]}"}; do
        if [[ "${expect_val}" = "--host" ]]; then
          if ! is_loopback_host "${arg}"; then
            printf "Error: lean-probe non-loopback --host ('%s') is disabled in this Homebrew build (loopback/stdio only).\\n" "${arg}" >&2
            exit 2
          fi
          expect_val=""
          continue
        elif [[ -n "${expect_val}" ]]; then
          expect_val=""
          continue
        fi

        case "${arg}" in
          --)
            break
            ;;
          --host)
            expect_val="--host"
            ;;
          --host=*)
            host_val="${arg#--host=}"
            if ! is_loopback_host "${host_val}"; then
              printf "Error: lean-probe non-loopback --host ('%s') is disabled in this Homebrew build (loopback/stdio only).\\n" "${host_val}" >&2
              exit 2
            fi
            ;;
          --cwd | --timeout-s | --local-repl-path | --lake-path | --code | --code-file)
            expect_val="${arg}"
            ;;
          --replacement | --replacement-file | --theorem-id | --cases-file | --runs)
            expect_val="${arg}"
            ;;
          --warmups | --external-command | --results-dir | --label | --case)
            expect_val="${arg}"
            ;;
          --max-declarations | --max-cutoffs | --client | --skills-dir | --home)
            expect_val="${arg}"
            ;;
          -*)
            ;;
          *)
            if [[ "${seen_subcmd}" -eq 0 ]]; then
              seen_subcmd=1
              case "${arg}" in
                update | self-update | upgrade)
                  printf '%s\\n' "Error: Homebrew manages lean-probe upgrades. Run: brew upgrade artagon/aitools/lean-probe" >&2
                  exit 2
                  ;;
              esac
            fi
            ;;
        esac
      done

      if [[ "${expect_val}" = "--host" ]]; then
        printf '%s\\n' "Error: --host requires a loopback address (127.0.0.1, localhost, or ::1)." >&2
        exit 2
      fi

      exec "#{libexec}/bin/lean-probe" ${args[@]+"${args[@]}"}
    SH
    chmod 0755, bin/"lean-probe"
  end

  def caveats
    <<~EOS
      Homebrew manages upgrades; do not run `lean-probe update`, `self-update`, or `upgrade`. Use:
        brew upgrade artagon/aitools/lean-probe

      Hardened offline-first defaults in `lean-probe`:
        - `LEAN_PROBE_AUTO_BUILD=0` (stdio-safe; no automatic `lake build` or cache downloads)
        - `LEAN_PROBE_ALLOW_REPL_DOWNLOAD=0` (fail closed when no pre-staged local REPL exists
          rather than cloning `augustepoiroux/repl` from GitHub)
        - `ELAN_GITHUB_TOKEN_SOURCE=none` and `DO_NOT_TRACK=1`

      To check Lean 4 projects offline, install `elan-init` (or set `LEAN_PROBE_LAKE_PATH`) and
      provide a pre-built local REPL in `.lake/packages/repl` or via `--local-repl-path` /
      `LEAN_PROBE_LOCAL_REPL_PATH`. To opt in to on-demand LeanInteract REPL cloning under
      `${XDG_CACHE_HOME:-$HOME/.cache}/lean-interact`, set `LEAN_PROBE_ALLOW_REPL_DOWNLOAD=1`.

      Register the local stdio MCP server with:
        #{opt_bin}/lean-probe mcp

      The upstream usage skill is staged passively under:
        #{opt_pkgshare}/skills/lean-probe/SKILL.md

      This formula does not modify any agent configuration file during install.
    EOS
  end

  test do
    empty_home = testpath/"empty-home"
    empty_home.mkpath
    ENV["HOME"] = empty_home.to_s
    ENV["XDG_CACHE_HOME"] = (empty_home/".cache").to_s
    ENV["XDG_CONFIG_HOME"] = (empty_home/".config").to_s
    ENV["XDG_DATA_HOME"] = (empty_home/".local/share").to_s
    ENV["XDG_STATE_HOME"] = (empty_home/".local/state").to_s

    # 1. CLI version, zero-arg Bash 3.2 safety, and wrapper hardening checks.
    assert_equal "lean-probe #{version}", shell_output("#{bin}/lean-probe --version").strip
    assert_match "usage: lean-probe", shell_output("#{bin}/lean-probe 2>&1", 2)
    assert_match "brew upgrade artagon/aitools/lean-probe", shell_output("#{bin}/lean-probe update 2>&1", 2)
    assert_match "brew upgrade artagon/aitools/lean-probe", shell_output("#{bin}/lean-probe self-update 2>&1", 2)
    assert_match "brew upgrade artagon/aitools/lean-probe", shell_output("#{bin}/lean-probe upgrade 2>&1", 2)
    assert_match "non-loopback --host", shell_output("#{bin}/lean-probe mcp --host 0.0.0.0 2>&1", 2)
    assert_match "non-loopback --host", shell_output("#{bin}/lean-probe mcp --host=0.0.0.0 2>&1", 2)

    # 2. Clean error handling when outside any Lake project.
    not_a_proj = testpath/"not-a-project"
    not_a_proj.mkpath
    no_root = JSON.parse(shell_output("#{bin}/lean-probe status --cwd #{not_a_proj}", 1))
    refute no_root["available"]
    assert_equal ["no_project_root"], no_root["degraded_codes"]

    # Wrapper flag scanning must skip option values (e.g., --code "--host 0.0.0.0")
    # and stop at `--`.
    code_arg_check = JSON.parse(
      shell_output("#{bin}/lean-probe check --cwd #{not_a_proj} --code '--host 0.0.0.0'", 1),
    )
    assert_equal "no_project_root", code_arg_check["error_code"]
    refute_match "non-loopback --host", shell_output("#{bin}/lean-probe check -- --host 0.0.0.0 2>&1", 2)

    # 3. Missing-REPL fail-closed offline check inside a valid Lake project.
    no_repl_proj = testpath/"no-repl-project"
    no_repl_proj.mkpath
    (no_repl_proj/"lakefile.toml").write "name = \"demo\"\n"
    (no_repl_proj/"lean-toolchain").write "leanprover/lean4:v4.20.0\n"

    no_repl_status = JSON.parse(shell_output("#{bin}/lean-probe status --cwd #{no_repl_proj}"))
    assert no_repl_status["available"]
    assert_equal "", no_repl_status["repl_dir"]
    refute no_repl_status["warmed"]

    missing_repl = JSON.parse(
      shell_output("#{bin}/lean-probe check --cwd #{no_repl_proj} --code 'example : True := trivial'", 1),
    )
    refute missing_repl["success"]
    assert_equal "lean_interact_start_failed", missing_repl["error_code"]
    assert_match "automatic REPL download is disabled", missing_repl["error"]

    # 4. Pre-staged local REPL end-to-end check (CLI + stdio MCP server) with stub lake/REPL.
    staged_proj = testpath/"staged-project"
    repl_dir = staged_proj/".lake/packages/repl"
    (repl_dir/".lake/build/bin").mkpath
    (staged_proj/"lakefile.toml").write "name = \"staged\"\n"
    (staged_proj/"lean-toolchain").write "leanprover/lean4:v4.20.0\n"
    (repl_dir/"lean-toolchain").write "leanprover/lean4:v4.20.0\n"

    venv_py = libexec/"tools/lean-probe/bin/python"
    repl_bin = repl_dir/".lake/build/bin/repl"
    repl_bin.write <<~SH
      #!/bin/bash
      exec "#{venv_py}" -u -c '
      import json, sys
      buf = []
      for line in sys.stdin:
          if line.strip() == "":
              if buf:
                  json.loads("\\n".join(buf))
                  buf.clear()
                  sys.stdout.write(json.dumps({"env": 0, "messages": []}) + "\\n\\n")
                  sys.stdout.flush()
          else:
              buf.append(line)
      '
    SH
    chmod 0755, repl_bin

    stub_lake = testpath/"stub-lake"
    stub_lake.write <<~SH
      #!/bin/bash
      set -euo pipefail
      if [[ "${1:-}" = "env" ]]; then
        shift
        exec "$@"
      fi
      exit 0
    SH
    chmod 0755, stub_lake

    staged_status = JSON.parse(shell_output("#{bin}/lean-probe status --cwd #{staged_proj}"))
    assert staged_status["available"]
    assert_equal repl_dir.realpath.to_s, staged_status["repl_dir"]

    staged_check = JSON.parse(
      shell_output(
        "#{bin}/lean-probe check --cwd #{staged_proj} --lake-path #{stub_lake} " \
        "--code 'theorem demo : True := trivial'",
      ),
    )
    assert staged_check["success"]
    assert staged_check["ok"]

    # 5. Stdio MCP initialize + tools/list + tools/call round-trip (request/response).
    ENV["LEAN_PROBE_LAKE_PATH"] = stub_lake.to_s
    responses = {}
    IO.popen([bin/"lean-probe", "mcp"], "r+") do |io|
      send_msg = lambda do |msg|
        io.puts(msg.to_json)
        io.flush
      end
      recv_msg = lambda do
        line = io.gets
        refute_nil line, "lean-probe mcp closed stdout before replying"
        JSON.parse(line)
      end

      send_msg.call(
        jsonrpc: "2.0",
        id:      1,
        method:  "initialize",
        params:  {
          protocolVersion: "2025-06-18",
          capabilities:    {},
          clientInfo:      { name: "homebrew", version: "1" },
        },
      )
      responses[1] = recv_msg.call

      send_msg.call(jsonrpc: "2.0", method: "notifications/initialized")

      send_msg.call(jsonrpc: "2.0", id: 2, method: "tools/list")
      responses[2] = recv_msg.call

      send_msg.call(
        jsonrpc: "2.0",
        id:      3,
        method:  "tools/call",
        params:  { name: "lean_status", arguments: { cwd: staged_proj.to_s } },
      )
      responses[3] = recv_msg.call

      send_msg.call(
        jsonrpc: "2.0",
        id:      4,
        method:  "tools/call",
        params:  {
          name:      "lean_check",
          arguments: { cwd: staged_proj.to_s, code: "theorem t : True := trivial" },
        },
      )
      responses[4] = recv_msg.call

      io.close_write
      io.read
    end
    assert_predicate $CHILD_STATUS, :success?
    assert_equal "lean-probe", responses.dig(1, "result", "serverInfo", "name")
    assert_equal version.to_s, responses.dig(1, "result", "serverInfo", "version")
    assert_match "lean_check", responses.dig(1, "result", "instructions")

    tool_names = responses.dig(2, "result", "tools").map { |tool| tool["name"] }
    assert_equal %w[lean_check lean_check_target lean_status lean_proof_state lean_tactic lean_close_proof],
                 tool_names

    status_payload = JSON.parse(responses.dig(3, "result", "content", 0, "text"))
    assert status_payload["available"]
    assert_equal repl_dir.realpath.to_s, status_payload["repl_dir"]

    check_payload = JSON.parse(responses.dig(4, "result", "content", 0, "text"))
    assert check_payload["success"]
    assert check_payload["ok"]

    # 6. Verify passive skill staging and zero home/dotfile mutations.
    assert_path_exists pkgshare/"skills/lean-probe/SKILL.md"
    assert_match "name: lean-probe", shell_output("#{bin}/lean-probe install-skill --print")
    assert_empty empty_home.children
  end
end
