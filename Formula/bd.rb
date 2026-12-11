class Bd < Formula
  desc "Git-backed graph issue tracker for AI coding agents"
  homepage "https://github.com/gastownhall/beads"
  license "MIT"

  livecheck do
    url :stable
    strategy :github_latest
  end

  bottle do
    root_url "https://github.com/artagon/homebrew-aitools/releases/download/bd-1.3.4_2"
    sha256 cellar: :any_skip_relocation, arm64_tahoe:  "0c73ec0ff81a2349d3100e72ab193e202caf9b650ee1b691e0aad44e41c6a216"
    sha256 cellar: :any_skip_relocation, arm64_linux:  "1066a3ce396282f7d123ca8fe37809bbc1e692ee66fad4a41b06c0dcaca3defd"
    sha256 cellar: :any_skip_relocation, x86_64_linux: "4cfa5c42528bddc1f06e1d2206350c75e66df83567f122727b16e746c5ef7e4f"
  end

  # Upstream release binaries embed the Dolt engine and link only system libraries.
  on_macos do
    on_arm do
      url "https://github.com/gastownhall/beads/releases/download/v1.4.0/beads_1.4.0_darwin_arm64.tar.gz"
      sha256 "2bb68c65ba44767c92c8958ad75faab36b0586da00825430c7fb0af252720039"
    end
    on_intel do
      url "https://github.com/gastownhall/beads/releases/download/v1.4.0/beads_1.4.0_darwin_amd64.tar.gz"
      sha256 "bbf73cc13c9c40ab5a298c47ad61166e36855b331689021ff25a10d4b22944d5"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/gastownhall/beads/releases/download/v1.4.0/beads_1.4.0_linux_arm64.tar.gz"
      sha256 "aeeb3adf3bec5d6d85a682d6e45db42f674d0f874e4dd17b8cc75047dd233ad0"
    end
    on_intel do
      url "https://github.com/gastownhall/beads/releases/download/v1.4.0/beads_1.4.0_linux_amd64.tar.gz"
      sha256 "aa15ed0645ad56ccccfb152d636c88877a3b8715c5c0c4a517da72dab0b81c5d"
    end
  end

  conflicts_with "beads", because: "both install `bd` binaries"

  def install
    # Disable bd usage metrics, detached event flushing, and embedded Dolt gRPC
    # metrics during completion generation and at runtime.
    ENV["BD_DISABLE_METRICS"] = "1"
    ENV["BD_DISABLE_EVENT_FLUSH"] = "1"
    ENV["DOLT_METRICS_DISABLED"] = "1"
    ENV["DO_NOT_TRACK"] = "1"

    libexec.install "bd"
    chmod 0755, libexec/"bd"
    (bin/"bd").write <<~SH
      #!/bin/bash
      # Target contract: macOS /bin/bash 3.2+ wrapper.
      set -euo pipefail

      export BD_DISABLE_METRICS=1
      export BD_DISABLE_EVENT_FLUSH=1
      export DOLT_METRICS_DISABLED=1
      export DO_NOT_TRACK=1

      exec "#{libexec}/bd" "$@"
    SH
    chmod 0755, bin/"bd"

    doc.install "README.md"
    prefix.install "LICENSE"
    generate_completions_from_executable(libexec/"bd", "completion")
  end

  def caveats
    <<~EOS
      Homebrew manages upgrades via:
        brew upgrade artagon/aitools/bd

      The `bd` wrapper unconditionally enforces:
        BD_DISABLE_METRICS=1
        BD_DISABLE_EVENT_FLUSH=1
        DOLT_METRICS_DISABLED=1
        DO_NOT_TRACK=1
      suppressing anonymous usage metrics, detached `bd send-metrics` flushing,
      and embedded Dolt gRPC metrics while preserving `bd update` and `bd upgrade`.

      `bd init` writes AGENTS.md and agent setup files in the project unless you
      pass --skip-agents. Installing this formula modifies no agent configuration.
    EOS
  end

  test do
    ENV["HOME"] = testpath.to_s
    ENV["XDG_CONFIG_HOME"] = (testpath/".config").to_s

    # First verify all four effective child env vars are forced to 1 BEFORE the
    # fixture's first embedded-Dolt database operation.
    probe_src = (bin/"bd").read
    refute_nil probe_src.sub!(%Q(exec "#{libexec}/bd" "$@"), "exec /usr/bin/env")
    probe = testpath/"bd-env-probe"
    probe.write(probe_src)
    chmod 0755, probe

    override_env = {
      "BD_DISABLE_EVENT_FLUSH" => "0",
      "DOLT_METRICS_DISABLED"  => "0",
      "BD_DISABLE_METRICS"     => "0",
      "DO_NOT_TRACK"           => "0",
    }

    with_env(override_env) do
      child_env = shell_output(probe.to_s)
      assert_match(/^BD_DISABLE_METRICS=1$/, child_env)
      assert_match(/^BD_DISABLE_EVENT_FLUSH=1$/, child_env)
      assert_match(/^DOLT_METRICS_DISABLED=1$/, child_env)
      assert_match(/^DO_NOT_TRACK=1$/, child_env)

      assert_match "Anonymous usage metrics: OFF", shell_output("#{bin}/bd metrics")
      assert_match "bd version #{version}", shell_output("#{bin}/bd --version")

      # Seed a due metrics backlog under $HOME/.beads/eventsData and verify that
      # invoking wrapped bd under explicit *=0 overrides never touches .last-flush
      # or spawns a detached `bd send-metrics` flusher.
      events_dir = testpath/".beads/eventsData"
      events_dir.mkpath
      due_batch = events_dir/"due-test.evtq"
      due_batch.write("{}\n")
      flush_marker = events_dir/".last-flush"
      refute_path_exists flush_marker

      repo = testpath/"repo"
      repo.mkpath
      cd repo do
        system bin/"bd", "init", "--prefix", "brewtest",
               "--non-interactive", "--skip-hooks", "--skip-agents", "--quiet"
        assert_path_exists repo/".beads/config.yaml"

        issue = JSON.parse(shell_output("#{bin}/bd create 'Brew formula test' --json"))
        assert_equal "Brew formula test", issue["title"]
        issues = JSON.parse(shell_output("#{bin}/bd list --json"))
        assert_equal [issue["id"]], issues.map { |entry| entry["id"] }
      end

      refute_path_exists flush_marker
      assert_path_exists due_batch
    end
    assert_path_exists prefix/"LICENSE"
    refute_path_exists testpath/".claude"
    refute_path_exists testpath/".codex"
    refute_path_exists testpath/".gemini"
    refute_path_exists testpath/".agents"
  end
end
