class Waza < Formula
  desc "Evaluate and benchmark AI agent workflows, custom agents, and skills"
  homepage "https://microsoft.github.io/waza/"
  url "https://github.com/microsoft/waza/archive/refs/tags/v0.42.3.tar.gz"
  sha256 "73a033fb93e474ec8ddedc359b34f32969dd320cb7975fbf8992d39b585ee36f"
  license "MIT"
  head "https://github.com/microsoft/waza.git", branch: "main"

  livecheck do
    url :stable
    regex(/^v?(\d+(?:\.\d+)+)$/i)
    strategy :github_releases
  end

  bottle do
    root_url "https://github.com/artagon/homebrew-aitools/releases/download/waza-0.42.1"
    sha256 cellar: :any_skip_relocation, arm64_tahoe:  "6c65c76a757fcf15e74577066c7d05934ce7bab709f93a83e11f64b334e9dee7"
    sha256 cellar: :any_skip_relocation, arm64_linux:  "c3edc603e7f9f6521dcad734ea62fce804b19c2b2e3d08a6d683c9465254e19c"
    sha256 cellar: :any,                 x86_64_linux: "283a1d9760f2a18181d043ff3413e52e9418a3599a47e460f8db3890b9f2f4cd"
  end

  depends_on "go" => :build
  depends_on "node" => :build

  def install
    ENV["PLAYWRIGHT_SKIP_BROWSER_DOWNLOAD"] = "1"
    cd "web" do
      system "npm", "ci", "--ignore-scripts"
      system "npm", "run", "build"
    end

    ldflags = "-s -w -X main.version=#{version}"
    system "go", "build", *std_go_args(output: libexec/"waza", ldflags:), "./cmd/waza"
    generate_completions_from_executable(libexec/"waza", "completion")

    (pkgshare/"skills").install "skills/waza", "skills/waza-interactive"

    (bin/"waza").write <<~SH
      #!/bin/bash
      # Target contract: macOS /bin/bash 3.2+ wrapper.
      set -euo pipefail

      export WAZA_NO_UPDATE_CHECK="${WAZA_NO_UPDATE_CHECK:-1}"

      seen_subcmd=0
      for arg in "$@"; do
        case "${arg}" in
          --)
            break
            ;;
          -*)
            ;;
          *)
            if [[ "${seen_subcmd}" -eq 0 ]]; then
              seen_subcmd=1
              if [[ "${arg}" = "update" ]]; then
                printf '%s\\n' "Error: Homebrew manages waza upgrades. Run: brew upgrade artagon/aitools/waza" >&2
                exit 2
              fi
            fi
            ;;
        esac
      done

      exec "#{libexec}/waza" "$@"
    SH
    chmod 0755, bin/"waza"
  end

  def caveats
    <<~EOS
      Homebrew manages upgrades; do not run `waza update`. Use:
        brew upgrade artagon/aitools/waza

      Startup update checks are disabled by default (`WAZA_NO_UPDATE_CHECK=1`).

      Bundled agent skills are installed under:
        #{opt_pkgshare}/skills

      This formula does not modify any agent configuration file.
    EOS
  end

  test do
    ENV["HOME"] = testpath.to_s
    assert_match version.to_s, shell_output("#{bin}/waza --version")
    assert_match "brew upgrade artagon/aitools/waza", shell_output("#{bin}/waza update 2>&1", 2)

    proj = testpath/"eval-demo"
    proj.mkpath
    # Pipe empty stdin so waza init runs non-interactively under Homebrew's test PTY.
    pipe_output("#{bin}/waza init --no-skill #{proj}", "", 0)
    assert_path_exists proj/".waza.yaml"
    assert_path_exists proj/"skills"
    assert_path_exists proj/"evals"
    assert_path_exists pkgshare/"skills/waza/SKILL.md"
    assert_path_exists pkgshare/"skills/waza-interactive/SKILL.md"
  end
end
