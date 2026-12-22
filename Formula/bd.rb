class Bd < Formula
  desc "Git-backed graph issue tracker for AI coding agents"
  homepage "https://github.com/gastownhall/beads"
  license "MIT"

  livecheck do
    url :stable
    strategy :github_latest
  end

  bottle do
    root_url "https://github.com/artagon/homebrew-aitools/releases/download/bd-1.4.0"
    sha256 cellar: :any_skip_relocation, arm64_tahoe:  "661f546dea9785e2bb9cfc290e4e601f9be0a4a8194eadc3d51a14c15c6d9821"
    sha256 cellar: :any_skip_relocation, arm64_linux:  "39b9254ab7096055c27df7e61b7db20c8b8a89486faa4bf412d03e754d3b5d2f"
    sha256 cellar: :any_skip_relocation, x86_64_linux: "cd2c8a5a8cd4bc86a0f10972bccec62f7aa2ebdde234806b0e48138be234ab86"
  end

  # Upstream release binaries embed the Dolt engine and link only system libraries.
  on_macos do
    on_arm do
      url "https://github.com/gastownhall/beads/releases/download/v1.4.2/beads_1.4.2_darwin_arm64.tar.gz"
      sha256 "78456b1e8db1f77033b36237adcb77212c68882d57148eae7d530af0758e7673"
    end
    on_intel do
      url "https://github.com/gastownhall/beads/releases/download/v1.4.2/beads_1.4.2_darwin_amd64.tar.gz"
      sha256 "cfbfdff8a78cba9b95177dc1090d0dc95f9b7dd658d123fc9423c4c83f95baeb"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/gastownhall/beads/releases/download/v1.4.2/beads_1.4.2_linux_arm64.tar.gz"
      sha256 "984bb87255cba294343b22cc2e783531edf2e08842a1eb4b5568313dd80f3318"
    end
    on_intel do
      url "https://github.com/gastownhall/beads/releases/download/v1.4.2/beads_1.4.2_linux_amd64.tar.gz"
      sha256 "14b7d8edd3c45a1799f45bdfdfcf1a57dd85a83ec05432d9bcc8f4eb434d676b"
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
