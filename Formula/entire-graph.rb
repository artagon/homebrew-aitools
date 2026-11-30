class EntireGraph < Formula
  desc "Deterministic local code graph for coding agents"
  homepage "https://github.com/entireio/entire-graph"
  url "https://github.com/entireio/entire-graph/archive/refs/tags/v0.6.0.tar.gz"
  sha256 "112137cac1dcb883cc35146500c062a584b315b57d2e4e4394b957f7ee2ae579"
  license "MIT"
  revision 1
  head "https://github.com/entireio/entire-graph.git", branch: "main"

  livecheck do
    url :stable
    strategy :github_latest
  end

  bottle do
    root_url "https://github.com/artagon/homebrew-aitools/releases/download/entire-graph-0.6.0"
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_tahoe:  "9272de427ca19fa81eaff0021e45c4b40bc52d3791b83e7478e4527669ab271e"
    sha256 cellar: :any,                 arm64_linux:  "daf039e6afc675f00c83f35cf88f96ebe603ccfe121678517089d519863e7e24"
    sha256 cellar: :any,                 x86_64_linux: "fea6759084cfe1d319842b134470f75691da95905310696b0bf269c8831c796c"
  end

  depends_on "go" => :build

  resource "artagon-plugins" do
    url "https://github.com/artagon/homebrew-aitools/archive/a5991662d1904fae839527a0f184222967280c71.tar.gz"
    sha256 "295342f5e14cdb13f3d7827f6a819d689622d902fe71213e4370d15d5609b9ca"
  end

  def install
    # Allow opt-in Claude prompt-context hook usage with standalone `entire-graph`
    # when `entire-cli` (`entire`) is not installed alongside it.
    inreplace "scripts/entire-graph-prompt-context.py",
              [
                '    entire = safe_path_executable("entire", env)',
                '    return [entire, "graph"] if entire else None',
              ].join("\n"),
              [
                '    entire = safe_path_executable("entire", env)',
                "    if entire:",
                '        return [entire, "graph"]',
                '    standalone = safe_path_executable("entire-graph", env)',
                "    return [standalone] if standalone else None",
              ].join("\n")

    # Stop ascending the same-volume traversal anchor at the highest ancestor
    # openable by os.OpenRoot so Landlock sandboxes (which grant read access on
    # non-denied children of `/` without opening `/`) do not fail closed with EACCES.
    inreplace "internal/sem/path_volume_unix.go",
              [
                "\t\tparentDevice, parentOK := fileSystemDevice(parentInfo)",
                "\t\tif !parentOK || parentDevice != device {",
                "\t\t\tbreak",
                "\t\t}",
                "\t\troot = parent",
              ].join("\n"),
              [
                "\t\tparentDevice, parentOK := fileSystemDevice(parentInfo)",
                "\t\tif !parentOK || parentDevice != device {",
                "\t\t\tbreak",
                "\t\t}",
                "\t\tprobeRoot, openErr := os.OpenRoot(parent)",
                "\t\tif openErr != nil {",
                "\t\t\tbreak",
                "\t\t}",
                "\t\t_ = probeRoot.Close()",
                "\t\troot = parent",
              ].join("\n")

    ENV["CGO_ENABLED"] = "1"
    ldflags = "-s -w -X main.version=v#{version}"
    system "go", "build", *std_go_args(output: libexec/"entire-graph", ldflags:), "./cmd/entire-graph"
    libexec.install "entire-plugin.yml"
    bin.install_symlink libexec/"entire-graph"

    prefix.install "NOTICES"

    pkgshare.install ".claude-plugin", "hooks"
    pkgshare.install_symlink libexec/"entire-plugin.yml"
    (pkgshare/"scripts").install "scripts/entire-graph-prompt-context.py",
                                 "scripts/entire-graph-statusline.sh"
    chmod 0755, [
      pkgshare/"scripts/entire-graph-prompt-context.py",
      pkgshare/"scripts/entire-graph-statusline.sh",
    ]
    pkgshare.install_symlink bin/"entire-graph"

    apm_dir = pkgshare/"apm/#{name}"
    apm_dir.mkpath
    resource("artagon-plugins").stage do
      cp_r "plugins/artagon-entire-graph/skills", apm_dir/"skills"
      (pkgshare/"plugins").mkpath
      cp_r "plugins/artagon-entire-graph", pkgshare/"plugins/artagon-entire-graph"
    end
    (apm_dir/"apm.yml").write <<~YAML
      name: entire-graph
      version: "#{version}"
      description: "Portable Entire Graph workflows for code search, symbol relations, blast-radius impact, semantic Git diffs, setup, and stats."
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
  end

  def caveats
    <<~EOS
      Run standalone against any Git repository (`git` 2.36+):
        entire-graph query --repo . --profile full --head --format agent --query "<task>"
        entire-graph impact --repo . --head --symbol <Name>

      If `entire-cli` is installed, register the `entire graph` plugin from:
        #{opt_libexec}/entire-graph

      Bundled agent skills, OpenAPM package, passive multi-agent plugin, opt-in
      Claude Code hooks, and statusline scripts are staged under:
        #{opt_pkgshare}/skills
        #{opt_pkgshare}/apm/#{name}
        #{opt_pkgshare}/plugins/artagon-entire-graph
        #{opt_pkgshare}/hooks
        #{opt_pkgshare}/scripts

      Install or upgrade with:
        brew install artagon/aitools/entire-graph
        brew upgrade artagon/aitools/entire-graph

      Installing or upgrading artagon/aitools/entire-graph never modifies agent
      or repository configuration files (`entire-graph setup --repo .` is strictly
      opt-in).
    EOS
  end

  test do
    home = testpath/"home"
    home.mkpath
    ENV["HOME"] = home.to_s
    ENV["XDG_CACHE_HOME"] = (testpath/"cache").to_s
    ENV["XDG_CONFIG_HOME"] = (testpath/"config").to_s
    ENV["GIT_CONFIG_GLOBAL"] = File::NULL
    ENV["GIT_CONFIG_SYSTEM"] = File::NULL

    assert_equal "v#{version}", shell_output("#{bin}/entire-graph version").strip

    doctor = JSON.parse(shell_output("#{bin}/entire-graph doctor --json"))
    assert_equal "entire-graph", doctor["provider"]
    assert_equal "v#{version}", doctor["version"]
    assert doctor["no_egress"]
    refute doctor.dig("phase_1_local_only", "upload_telemetry")

    caps = JSON.parse(shell_output("#{bin}/entire-graph capabilities --json"))
    assert_includes caps.fetch("semantic_languages"), "Go"
    refute caps.dig("features_requiring_network_access", "telemetry_upload")

    repo = testpath/"repo"
    repo.mkpath
    (repo/"go.mod").write <<~EOS
      module example.com/demo

      go 1.24
    EOS
    (repo/"billing.go").write <<~GO
      package demo

      func ComputeInvoiceTotal(subtotal int, tax int) int {
      \treturn subtotal + tax
      }
    GO
    (repo/"checkout.go").write <<~GO
      package demo

      func FinalizeOrder(subtotal int) int {
      \treturn ComputeInvoiceTotal(subtotal, 5)
      }
    GO

    system "git", "-C", repo, "init", "-q", "-b", "main"
    system "git", "-C", repo, "add", "."
    system "git", "-C", repo, "-c", "user.name=Brew Test", "-c", "user.email=test@example.com",
           "commit", "-q", "-m", "initial"

    health = JSON.parse(shell_output("#{bin}/entire-graph health --repo #{repo} --json"))
    assert_equal "ok", health.dig("completeness", "health", "status")
    assert_equal 2, health.dig("counts", "symbols")

    query_out = shell_output(
      "#{bin}/entire-graph query --repo #{repo} --profile full --head --format agent --query 'compute invoice total'",
    )
    assert_match "billing.go:3-5 ComputeInvoiceTotal", query_out

    impact_out = shell_output("#{bin}/entire-graph impact --repo #{repo} --head --symbol ComputeInvoiceTotal")
    assert_match "FinalizeOrder (checkout.go:4)", impact_out

    assert_path_exists prefix/"NOTICES"
    assert_path_exists libexec/"entire-plugin.yml"
    assert_path_exists pkgshare/"entire-plugin.yml"
    %w[entire-graph-diff entire-graph-search entire-graph-setup entire-graph-stats].each do |skill_name|
      assert_path_exists pkgshare/"skills"/skill_name/"SKILL.md"
      assert_path_exists pkgshare/"apm/#{name}/skills"/skill_name/"SKILL.md"
    end
    assert_path_exists pkgshare/"skills/entire-graph-stats/references/upstream/UPSTREAM-SKILL.md"
    assert_path_exists pkgshare/"hooks/hooks.json"
    assert_path_exists pkgshare/".claude-plugin/plugin.json"
    assert_predicate pkgshare/"scripts/entire-graph-prompt-context.py", :executable?
    assert_predicate pkgshare/"scripts/entire-graph-statusline.sh", :executable?

    apm_yml = pkgshare/"apm/#{name}/apm.yml"
    assert_path_exists apm_yml
    assert_match "license: MIT", apm_yml.read
    refute_match(/^targets:/, apm_yml.read)
    refute_path_exists pkgshare/"apm/#{name}/apm.lock.yaml"
    assert_path_exists pkgshare/"apm/#{name}/skills"
    refute_predicate pkgshare/"apm/#{name}/skills", :symlink?
    assert_empty (pkgshare/"apm/#{name}").glob("**/*", File::FNM_DOTMATCH).select(&:symlink?)
    assert_path_exists pkgshare/"plugins/artagon-entire-graph/.claude-plugin/plugin.json"

    refute_path_exists home/".claude"
    refute_path_exists home/".codex"
    refute_path_exists home/".gemini"
    refute_path_exists home/".agents"
  end
end
