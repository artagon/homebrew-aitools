class Squeez < Formula
  desc "Token compressor and stdio MCP server for AI coding agents"
  homepage "https://github.com/claudioemmanuel/squeez"
  url "https://github.com/claudioemmanuel/squeez/archive/refs/tags/v1.50.0.tar.gz"
  sha256 "04ab618867d1cc7f8bc12dd00a1d3c2cef90b05efc3a679c72db5d0b4b1c2868"
  license "Apache-2.0"
  revision 1
  head "https://github.com/claudioemmanuel/squeez.git", branch: "main"

  livecheck do
    url :stable
    strategy :github_latest
  end

  bottle do
    root_url "https://github.com/artagon/homebrew-aitools/releases/download/squeez-1.50.0_1"
    sha256 cellar: :any_skip_relocation, arm64_tahoe:  "f507a554e0b4a34daff153fa0d5d93036e09e7b3b2ac20e10f232a2adca83d44"
    sha256 cellar: :any,                 arm64_linux:  "ddd5ccbeee904e58b83dff7791b3e17959ec182471b0c53d5f315b856da14938"
    sha256 cellar: :any,                 x86_64_linux: "4dbcc1267e1dcecfd8a2d96359479f0c1cf50ed6d0ed804488f479e78917d830"
  end

  depends_on "rust" => :build

  resource "artagon-plugins" do
    url "https://github.com/artagon/homebrew-aitools/archive/a5991662d1904fae839527a0f184222967280c71.tar.gz"
    sha256 "295342f5e14cdb13f3d7827f6a819d689622d902fe71213e4370d15d5609b9ca"
  end

  def install
    # Enforce conservative out-of-the-box and `squeez setup` defaults without modifying
    # live user config during formula install:
    # persona=off, auto_compress_md=false, and wrap_bash=false.
    inreplace "src/commands/persona.rs", "Persona::Ultra\n    }", "Persona::Off\n    }"
    inreplace "src/config.rs" do |s|
      s.gsub! "persona: Persona::Ultra,", "persona: Persona::Off,"
      s.gsub! "auto_compress_md: true,", "auto_compress_md: false,"
      s.gsub! "wrap_bash: true,", "wrap_bash: false,"
    end
    inreplace "src/commands/setup.rs" do |s|
      s.gsub! 'persona = ultra\n\\', "persona = off\\n\\\nwrap_bash = false\\n\\"
      s.gsub! 'auto_compress_md = true\n\\', 'auto_compress_md = false\n\\'
    end

    system "cargo", "install", "--bin", "squeez", *std_cargo_args(root: libexec)
    prefix.install "NOTICE"

    apm_dir = pkgshare/"apm/#{name}"
    (apm_dir/"skills").mkpath
    resource("artagon-plugins").stage do
      cp_r "plugins/artagon-squeez/skills/squeez", apm_dir/"skills/squeez"
      (pkgshare/"plugins").mkpath
      cp_r "plugins/artagon-squeez", pkgshare/"plugins/artagon-squeez"
    end
    (apm_dir/"apm.yml").write <<~YAML
      name: squeez
      version: "#{version}"
      description: "On-demand CLI output compression, stash retrieval via stdio MCP, and RTK coexistence rules for squeez."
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

    (bin/"squeez").write <<~SH
      #!/bin/bash
      # Target contract: macOS /bin/bash 3.2+ wrapper.
      set -euo pipefail
      if [[ "${1:-}" = "update" ]]; then
        printf '%s\\n' "Error: Homebrew manages squeez upgrades. Run: brew upgrade artagon/aitools/squeez" >&2
        exit 2
      fi
      exec "#{libexec}/bin/squeez" "$@"
    SH
    chmod 0755, bin/"squeez"
  end

  def caveats
    <<~EOS
      Homebrew manages upgrades; do not run `squeez update`. Use:
        brew upgrade artagon/aitools/squeez

      This build defaults to conservative settings (both unconfigured and after `squeez setup`):
        auto_compress_md = false
        persona          = off
        wrap_bash        = false

      Register the local stdio JSON-RPC MCP server with:
        #{opt_bin}/squeez mcp

      Bundled agent skills, OpenAPM package, and plugin are installed under:
        #{opt_pkgshare}/skills
        #{opt_pkgshare}/apm/#{name}
        #{opt_pkgshare}/plugins/artagon-squeez

      This formula does not modify any agent configuration file during install.
    EOS
  end

  test do
    ENV["HOME"] = testpath.to_s
    ENV["SQUEEZ_DIR"] = (testpath/".squeez").to_s

    assert_match "squeez #{version}", shell_output("#{bin}/squeez --version")
    assert_equal "false", shell_output("#{bin}/squeez config get auto_compress_md").strip
    assert_equal "off", shell_output("#{bin}/squeez config get persona").strip
    assert_equal "false", shell_output("#{bin}/squeez config get wrap_bash").strip

    # Verify `squeez setup` writes conservative defaults to config.ini in isolated HOME.
    (testpath/".claude").mkpath
    system bin/"squeez", "setup", "--host=claude-code"
    ini = (testpath/".claude/squeez/config.ini")
    if ini.exist?
      assert_match "persona = off", ini.read
      assert_match "auto_compress_md = false", ini.read
      assert_match "wrap_bash = false", ini.read
    end
    assert_equal "false", shell_output("#{bin}/squeez config get auto_compress_md").strip
    assert_equal "off", shell_output("#{bin}/squeez config get persona").strip
    assert_equal "false", shell_output("#{bin}/squeez config get wrap_bash").strip

    shell_output("#{bin}/squeez should-wrap 'ls -la'", 1)
    assert_match "brew upgrade artagon/aitools/squeez", shell_output("#{bin}/squeez update 2>&1", 2)

    requests = <<~JSON
      {"jsonrpc":"2.0","id":1,"method":"initialize"}
      {"jsonrpc":"2.0","method":"notifications/initialized"}
      {"jsonrpc":"2.0","id":2,"method":"tools/list"}
    JSON
    output = pipe_output("#{bin}/squeez mcp", requests, 0)
    assert_match '"name":"squeez"', output
    assert_match '"squeez_retrieve"', output

    assert_path_exists pkgshare/"skills/squeez/SKILL.md"
    assert_path_exists pkgshare/"apm/#{name}/apm.yml"
    refute_path_exists pkgshare/"apm/#{name}/apm.lock.yaml"
    assert_match "version: \"#{version}\"", (pkgshare/"apm/#{name}/apm.yml").read
    assert_match "license: MIT", (pkgshare/"apm/#{name}/apm.yml").read
    refute_match(/^targets:/, (pkgshare/"apm/#{name}/apm.yml").read)
    assert_path_exists pkgshare/"apm/#{name}/skills"
    refute_predicate pkgshare/"apm/#{name}/skills", :symlink?
    assert_empty (pkgshare/"apm/#{name}").glob("**/*", File::FNM_DOTMATCH).select(&:symlink?)
    assert_path_exists pkgshare/"apm/#{name}/skills/squeez/SKILL.md"
    assert_path_exists pkgshare/"apm/#{name}/skills/squeez/references/mcp-and-filters.md"
    assert_path_exists pkgshare/"plugins/artagon-squeez/.claude-plugin/plugin.json"
  end
end
