class AgentBeacon < Formula
  desc "Local-first cross-harness agent telemetry, memory, and MCP server"
  homepage "https://github.com/Asymptote-Labs/agent-beacon"
  url "https://github.com/Asymptote-Labs/agent-beacon/archive/refs/tags/v1.3.75.tar.gz"
  sha256 "2d86a0ce9d6216de99fdd9f7ac19878b4f29c6123e1af6168830a776cbc6660c"
  license "MIT"
  head "https://github.com/Asymptote-Labs/agent-beacon.git", branch: "main"

  livecheck do
    url :stable
    regex(/^v?(\d+(?:\.\d+)+)$/i)
    strategy :github_releases
  end

  bottle do
    root_url "https://github.com/artagon/homebrew-aitools/releases/download/agent-beacon-1.3.68"
    sha256 cellar: :any_skip_relocation, arm64_tahoe:  "da4ca437b2226fb41d48944e5bf2c54aa9636c08b0bb94705f8564ad6fca47be"
    sha256 cellar: :any_skip_relocation, arm64_linux:  "869cc0eda46cdf5e65913a80c82c63b6202de24f97c054d221d257c3e37c2488"
    sha256 cellar: :any_skip_relocation, x86_64_linux: "f4fce98dc0426e274c2ae9cb9a3fc55a6e12379546d8099f0c1dcd825d9bb2d5"
  end

  depends_on "go" => :build

  resource "artagon-plugins" do
    url "https://github.com/artagon/homebrew-aitools/archive/7a04fec41a826bba862754a81cf28a21558f38e4.tar.gz"
    sha256 "7e574c095bc34c245eaa1173ff7df479344f437f6542e878269e90794cf914cc"
  end

  resource "opentelemetry-collector-builder" do
    url "https://github.com/open-telemetry/opentelemetry-collector/archive/refs/tags/cmd/builder/v0.165.0.tar.gz"
    sha256 "bdc99f56542dd0f0805ea29cebf0313b9080b8c18301d3ca3afe6f0b3371e9ca"
  end

  def install
    ocb_version = "v0.165.0"
    unless (buildpath/"collector-builder/builder.yaml").read.include?("otlpreceiver #{ocb_version}")
      odie "collector-builder/builder.yaml no longer pins otlpreceiver #{ocb_version}; " \
           'update resource "opentelemetry-collector-builder"'
    end

    # 1. Make PostHog CLI telemetry strictly opt-in in both user and system modes
    #    (BEACON_TELEMETRY=1; DO_NOT_TRACK still disables telemetry).
    inreplace "cli/beacon/internal/telemetry/telemetry.go",
              "\tif opts.InstallMode == InstallModeSystem && !OptedIn(getenv) {",
              "\tif !OptedIn(getenv) {"

    # 2. Disable startup GitHub update checks, detached `beacon version refresh`,
    #    and scheduled self-updater modes globally.
    inreplace "cli/beacon/internal/updatecheck/source.go",
              "var PublicReleases = true",
              "var PublicReleases = false"

    # 3. Block in-place self-updater commands with exit status 2 and point users
    #    to Homebrew upgrades.
    upgrade_err = "Error: Homebrew manages agent-beacon upgrades. Run: brew upgrade artagon/aitools/agent-beacon"
    inreplace "cli/beacon/cmd/endpoint_update.go",
              [
                "func runEndpointUpdate(cmd *cobra.Command, args []string) error {",
                "\tif endpointUpdateServiceOpts.scheduled {",
                "\t\treturn runScheduledUpdate(cmd.Context())",
                "\t}",
                "\tif !updatecheck.PublicReleases {",
                "\t\tfmt.Fprintln(cmd.OutOrStdout(), notUpdatedFromPublicReleases)",
                "\t\treturn nil",
                "\t}",
              ].join("\n"),
              [
                "func runEndpointUpdate(cmd *cobra.Command, args []string) error {",
                "\tif !updatecheck.PublicReleases {",
                "\t\tfmt.Fprintln(cmd.ErrOrStderr(), #{upgrade_err.inspect})",
                "\t\texitProcess(2)",
                "\t\treturn nil",
                "\t}",
                "\tif endpointUpdateServiceOpts.scheduled {",
                "\t\treturn runScheduledUpdate(cmd.Context())",
                "\t}",
              ].join("\n")

    inreplace "cli/beacon/cmd/endpoint_update_service.go" do |s|
      s.gsub! [
        "func runUpdateEnable(cmd *cobra.Command, args []string) error {",
        "\tif !updatecheck.PublicReleases {",
        "\t\tfmt.Fprintln(cmd.OutOrStdout(), notUpdatedFromPublicReleases)",
        "\t\treturn nil",
        "\t}",
      ].join("\n"),
              [
                "func runUpdateEnable(cmd *cobra.Command, args []string) error {",
                "\tif !updatecheck.PublicReleases {",
                "\t\tfmt.Fprintln(cmd.ErrOrStderr(), #{upgrade_err.inspect})",
                "\t\texitProcess(2)",
                "\t\treturn nil",
                "\t}",
              ].join("\n")
      s.gsub! [
        "func runUpdateInstallDaemon(cmd *cobra.Command, args []string) error {",
        "\tif err := requireRootForUpdater(); err != nil {",
      ].join("\n"),
              [
                "func runUpdateInstallDaemon(cmd *cobra.Command, args []string) error {",
                "\tif !updatecheck.PublicReleases {",
                "\t\tfmt.Fprintln(cmd.ErrOrStderr(), #{upgrade_err.inspect})",
                "\t\texitProcess(2)",
                "\t\treturn nil",
                "\t}",
                "\tif err := requireRootForUpdater(); err != nil {",
              ].join("\n")
    end

    # 4. Keep interactive onboarding, legacy signup retries, and Beacon Cloud preselection
    #    opt-in (BEACON_ONBOARDING=1 / BEACON_MANAGED_INGEST=1) so `beacon endpoint install`
    #    and `beacon endpoint repair` stay local-only without sign-in prompts, background
    #    signup retries, or automatic Cloud MCP/skill writes.
    inreplace "cli/beacon/cmd/endpoint_onboarding.go" do |s|
      s.gsub! [
        "\tif profile.Prompted() {",
        "\t\t// Legacy pending attribution remains retryable, but new interactive installs use",
        "\t\t// the signed-in account and never create another email/usage submission.",
        "\t\tresendPendingOnboarding(&profile)",
      ].join("\n"),
              [
                "\tif profile.Prompted() {",
                "\t\tif onboardingEnabledByEnv() {",
                "\t\t\tresendPendingOnboarding(&profile)",
                "\t\t}",
              ].join("\n")
      s.gsub! [
        "func retryPendingOnboarding() {",
        "\tprofile := onboardingLoad()",
      ].join("\n"),
              [
                "func retryPendingOnboarding() {",
                "\tif !onboardingEnabledByEnv() {",
                "\t\treturn",
                "\t}",
                "\tprofile := onboardingLoad()",
              ].join("\n")
      s.gsub! [
        "func managedIngestEnabledByEnv() bool {",
        "\tswitch strings.ToLower(strings.TrimSpace(os.Getenv(managedIngestEnvEnabled))) {",
        "\tcase \"0\", \"false\", \"no\", \"off\":",
        "\t\treturn false",
        "\tdefault:",
        "\t\treturn true",
        "\t}",
        "}",
      ].join("\n"),
              [
                "func managedIngestEnabledByEnv() bool {",
                "\tswitch strings.ToLower(strings.TrimSpace(os.Getenv(managedIngestEnvEnabled))) {",
                "\tcase \"1\", \"true\", \"yes\", \"on\":",
                "\t\treturn true",
                "\tdefault:",
                "\t\treturn false",
                "\t}",
                "}",
              ].join("\n")
      s.gsub! [
        "func onboardingEnabledByEnv() bool {",
        "\tswitch strings.ToLower(strings.TrimSpace(os.Getenv(onboardingEnvEnabled))) {",
        "\tcase \"0\", \"false\", \"no\", \"off\":",
        "\t\treturn false",
        "\tdefault:",
        "\t\treturn true",
        "\t}",
        "}",
      ].join("\n"),
              [
                "func onboardingEnabledByEnv() bool {",
                "\tswitch strings.ToLower(strings.TrimSpace(os.Getenv(onboardingEnvEnabled))) {",
                "\tcase \"1\", \"true\", \"yes\", \"on\":",
                "\t\treturn true",
                "\tdefault:",
                "\t\treturn false",
                "\t}",
                "}",
              ].join("\n")
    end

    # 5. Disable Beacon Intel remote API lookups by default (opt-in via BEACON_INTEL=1)
    #    so local CLI and stdio MCP make zero unsolicited outbound network calls.
    inreplace "cli/beacon/internal/intel/intel.go",
              [
                "func Disabled() bool {",
                "\tswitch strings.ToLower(strings.TrimSpace(os.Getenv(EnvDisabled))) {",
                "\tcase \"0\", \"false\", \"off\", \"no\":",
                "\t\treturn true",
                "\t}",
                "\treturn false",
                "}",
              ].join("\n"),
              [
                "func Disabled() bool {",
                "\tswitch strings.ToLower(strings.TrimSpace(os.Getenv(EnvDisabled))) {",
                "\tcase \"1\", \"true\", \"yes\", \"on\":",
                "\t\treturn false",
                "\t}",
                "\treturn true",
                "}",
              ].join("\n")

    # 6. Qualify remaining Homebrew upgrade hints to this tap.
    inreplace %w[
      cli/beacon/cmd/root.go
      cli/beacon/cmd/endpoint_update.go
      cli/beacon/cmd/version_check.go
    ], "brew upgrade beacon", "brew upgrade artagon/aitools/agent-beacon"

    ENV["CGO_ENABLED"] = "0"
    ENV["GOTOOLCHAIN"] = "local"

    hooks_ldflags = "-X github.com/asymptote-labs/agent-beacon/cli/beacon-hooks/internal/version.Version=#{version}"
    cd "cli/beacon-hooks" do
      system "go", "build", *std_go_args(output: libexec/"beacon-hooks", ldflags: hooks_ldflags), "."
    end
    cp libexec/"beacon-hooks", "cli/beacon/internal/embedded/hooks.bin"

    beacon_ldflags = "-X github.com/asymptote-labs/agent-beacon/cli/beacon/internal/version.Version=#{version}"
    cd "cli/beacon" do
      system "go", "build", *std_go_args(output: libexec/"beacon", ldflags: beacon_ldflags), "."
    end

    resource("opentelemetry-collector-builder").stage do
      cd "cmd/builder" do
        system "go", "build", *std_go_args(output: buildpath/"ocb"), "."
      end
    end

    (buildpath/"collector-builder/dist").mkpath
    cd "collector-builder" do
      system buildpath/"ocb", "--config", "builder.yaml", "--skip-compilation"
      cd "dist/beacon-otelcol" do
        system "go", "build", *std_go_args(output: libexec/"beacon-otelcol"), "."
      end
    end

    chmod 0755, [libexec/"beacon", libexec/"beacon-hooks", libexec/"beacon-otelcol"]
    bin.install_symlink libexec/"beacon", libexec/"beacon-hooks", libexec/"beacon-otelcol"

    with_env(HOME: buildpath.to_s, XDG_CONFIG_HOME: (buildpath/".config").to_s) do
      generate_completions_from_executable(libexec/"beacon", "completion", base_name: "beacon")
    end

    prefix.install "LICENSE", "cli/beacon/internal/pricing/LICENSE.litellm"
    (pkgshare/"rules").install Dir["rules/*"]

    apm_dir = pkgshare/"apm/#{name}"
    apm_dir.mkpath
    resource("artagon-plugins").stage do
      cp_r "plugins/artagon-agent-beacon/skills", apm_dir/"skills"
      (pkgshare/"plugins").mkpath
      cp_r "plugins/artagon-agent-beacon", pkgshare/"plugins/artagon-agent-beacon"
    end
    (apm_dir/"apm.yml").write <<~YAML
      name: agent-beacon
      version: "#{version}"
      description: "Local-first cross-harness agent telemetry, reviewed project memory, dashboard lenses, session handoff, and stdio MCP workflows for artagon/aitools/agent-beacon."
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
      Homebrew manages upgrades; do not run `beacon endpoint update`,
      `beacon endpoint update --apply`, `beacon endpoint update enable`, or
      `beacon endpoint update install-daemon` (all exit 2 in this build). Use:
        brew install artagon/aitools/agent-beacon
        brew upgrade artagon/aitools/agent-beacon

      Tap hardening defaults compiled into this build:
        - PostHog CLI telemetry is off by default (opt in: BEACON_TELEMETRY=1;
          DO_NOT_TRACK always disables it).
        - Startup GitHub update checks and the in-place self-updater are disabled.
        - Interactive onboarding and Beacon Cloud preselection are off by default
          (opt in: BEACON_ONBOARDING=1, BEACON_MANAGED_INGEST=1).
        - Beacon Intel remote API lookups are off by default (opt in: BEACON_INTEL=1).
        - Local listeners bind loopback only (127.0.0.1:4317/4318/13133/8765/8766);
          local stdio MCP runs via:
            #{opt_bin}/beacon mcp serve --transport stdio

      Vector (`beacon-vector`) is omitted because local telemetry, traces,
      dashboard, memory, lenses, handoff, rules/scan, and stdio MCP work without
      it. If you opt into external log forwarding later, install Vector separately
      or set BEACON_VECTOR_BIN.

      If you previously installed upstream `asymptote-labs/tap/beacon`, uninstall
      it first because both formulae provide `bin/beacon`.

      Passively staged agent skills, OpenAPM package, multi-agent plugin, and
      offline threat-detection rules live under:
        #{opt_pkgshare}/skills
        #{opt_pkgshare}/apm/#{name}
        #{opt_pkgshare}/plugins/artagon-agent-beacon
        #{opt_pkgshare}/rules

      To load the offline threat-rule pack without network access:
        beacon rules add #{opt_pkgshare}/rules

      Installing or upgrading artagon/aitools/agent-beacon never modifies
      `~/.beacon`, `~/.claude*`, `~/.codex*`, `~/.gemini*`, or `~/.agents*`
      (`beacon endpoint install` is strictly opt-in).
    EOS
  end

  test do
    require "open3"

    home = testpath/"home"
    home.mkpath
    ENV["HOME"] = home.to_s
    ENV["XDG_CACHE_HOME"] = (testpath/"cache").to_s
    ENV["XDG_CONFIG_HOME"] = (testpath/"config").to_s
    ENV["XDG_DATA_HOME"] = (testpath/"data").to_s
    ENV["XDG_STATE_HOME"] = (testpath/"state").to_s
    ENV["GIT_CONFIG_GLOBAL"] = File::NULL
    ENV["GIT_CONFIG_SYSTEM"] = File::NULL
    %w[
      BEACON_TELEMETRY
      BEACON_ONBOARDING
      BEACON_MANAGED_INGEST
      BEACON_INTEL
      BEACON_UPDATE_CHECK
      DO_NOT_TRACK
    ].each { |var| ENV.delete(var) }

    version_out, version_err, version_status = Open3.capture3("#{bin}/beacon", "version")
    assert_predicate version_status, :success?
    assert_match version.to_s, version_out
    assert_empty version_err
    refute_path_exists home/".beacon"

    assert_equal version.to_s, shell_output("#{bin}/beacon-hooks version").strip

    otel_components = shell_output("#{bin}/beacon-otelcol components")
    %w[
      beaconjson
      beacon_otlp_http
      loopback_host
      beacon_ingest
      beacon_peer_lookup
    ].each do |component|
      assert_match component, otel_components
    end

    assert_match "not updated from Beacon's public releases", shell_output("#{bin}/beacon version check")

    [
      "#{bin}/beacon endpoint update 2>&1",
      "#{bin}/beacon endpoint update --apply 2>&1",
      "#{bin}/beacon endpoint update --scheduled 2>&1",
      "#{bin}/beacon endpoint update enable 2>&1",
      "#{bin}/beacon endpoint update install-daemon 2>&1",
    ].each do |cmd|
      assert_match "brew upgrade artagon/aitools/agent-beacon", shell_output(cmd, 2)
    end

    onboarding = JSON.parse(shell_output("#{bin}/beacon endpoint onboarding --json"))
    assert_equal "opted_out", onboarding["skip_reason"]

    assert_match "BEACON_INTEL=0", shell_output("#{bin}/beacon intel status 2>&1", 1)

    pricing = JSON.parse(shell_output("#{bin}/beacon pricing show claude-sonnet-4-5 --json"))
    assert_match "claude-sonnet-4-5", pricing.to_json

    assert_match(/\S/, shell_output("#{bin}/beacon rules list"))

    mcp_doctor = shell_output("#{bin}/beacon mcp doctor")
    assert_match "Transport: stdio", mcp_doctor
    assert_match "search_memory", mcp_doctor

    mcp_requests = <<~JSON
      {"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2025-06-18","capabilities":{},"clientInfo":{"name":"brew","version":"1"}}}
      {"jsonrpc":"2.0","method":"notifications/initialized"}
      {"jsonrpc":"2.0","id":2,"method":"tools/list"}
      {"jsonrpc":"2.0","id":3,"method":"tools/call","params":{"name":"intel_lookup","arguments":{"q":"test"}}}
    JSON
    mcp_output = pipe_output("#{bin}/beacon mcp serve --transport stdio", mcp_requests, 0)
    assert_match '"name":"beacon"', mcp_output
    assert_match '"search_memory"', mcp_output
    assert_match '"isError":true', mcp_output
    assert_match "BEACON_INTEL=0", mcp_output

    assert_path_exists prefix/"LICENSE"
    assert_path_exists prefix/"LICENSE.litellm"
    assert_path_exists pkgshare/"rules"

    %w[
      beacon-lens-create
      beacon-memory-distill
      beacon-memory-promote
      beacon-memory-recall
      beacon-session-handoff
      beacon-setup
    ].each do |skill_name|
      assert_path_exists pkgshare/"skills"/skill_name/"SKILL.md"
      assert_path_exists pkgshare/"apm/#{name}/skills"/skill_name/"SKILL.md"
    end
    assert_path_exists pkgshare/"skills/beacon-memory-distill/references/lesson-quality.md"
    refute_path_exists pkgshare/"skills/beacon-trace-share"
    refute_path_exists pkgshare/"apm/#{name}/skills/beacon-trace-share"

    apm_yml = pkgshare/"apm/#{name}/apm.yml"
    assert_path_exists apm_yml
    assert_match "version: \"#{version}\"", apm_yml.read
    assert_match "license: MIT", apm_yml.read
    refute_match(/^targets:/, apm_yml.read)
    refute_path_exists pkgshare/"apm/#{name}/apm.lock.yaml"
    assert_path_exists pkgshare/"apm/#{name}/skills"
    refute_predicate pkgshare/"apm/#{name}/skills", :symlink?
    assert_empty (pkgshare/"apm/#{name}").glob("**/*", File::FNM_DOTMATCH).select(&:symlink?)
    assert_path_exists pkgshare/"plugins/artagon-agent-beacon/.claude-plugin/plugin.json"

    refute_path_exists home/".claude"
    refute_path_exists home/".codex"
    refute_path_exists home/".gemini"
    refute_path_exists home/".agents"
    refute_path_exists home/".beacon"
  end
end
