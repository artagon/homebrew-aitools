class Vsp < Formula
  desc "Unified CLI and deterministic profile compiler for Artagon VS Code profiles"
  homepage "https://github.com/Artagon/artagon-vscode-profiles"
  license "MIT"

  livecheck do
    url :homepage
    strategy :github_latest
  end

  head do
    url "https://github.com/Artagon/artagon-vscode-profiles.git", branch: "main"
    depends_on "rust" => :build
  end

  on_macos do
    on_arm do
      url "https://github.com/Artagon/artagon-vscode-profiles/releases/download/v3.2.0/vsp-v3.2.0-aarch64-apple-darwin.tar.gz"
      sha256 "35c340ae37682a96b345a9641538e060fa2d7bfd4da1cbee91338035482df9bb"
    end

    on_intel do
      url "https://github.com/Artagon/artagon-vscode-profiles/releases/download/v3.2.0/vsp-v3.2.0-x86_64-apple-darwin.tar.gz"
      sha256 "3dbc210b5e7ae7a3bd9502dc65833d875ce2d1ca56bd77f182b6bcd93babc950"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/Artagon/artagon-vscode-profiles/archive/refs/tags/v3.2.0.tar.gz"
      sha256 "d41f8e515f4044d0143ea839b93828f46c78f8a62f82aaed9cc19bb84ccf8c36"
      depends_on "rust" => :build
    end

    on_intel do
      url "https://github.com/Artagon/artagon-vscode-profiles/releases/download/v3.2.0/vsp-v3.2.0-x86_64-unknown-linux-gnu.tar.gz"
      sha256 "22be7b407a67455243423046b86ec2679cfdf8140a8234012092bbd1cd80e876"
    end
  end

  def install
    if build.head? || (OS.linux? && Hardware::CPU.arm?)
      system "cargo", "install", *std_cargo_args(path: "crates/vsp")
    else
      bin.install "vsp"
    end

    # `vspcli` is the legacy command name. The binary starts its compatibility mode
    # when the basename of argv[0] is `vspcli`.
    bin.install_symlink "vsp" => "vspcli"

    generate_completions_from_executable(bin/"vsp", "completions")
    # The legacy command has its own completion script (`vspcli completions <shell>`).
    generate_completions_from_executable(bin/"vspcli", "completions", base_name: "vspcli")
  end

  def caveats
    <<~EOS
      `vspcli` is installed as a legacy compatibility symlink to `vsp`.

      Upgrade with:
        brew upgrade artagon/aitools/vsp
    EOS
  end

  test do
    assert_match "vsp #{version}", shell_output("#{bin}/vsp --version")

    # The catalog is embedded in the binary, so these commands need no checkout.
    system bin/"vsp", "dev", "validate"
    assert_match "rust", shell_output("#{bin}/vsp list")

    assert_match "vspcli #{version}", shell_output("#{bin}/vspcli --version")
    assert_match "rust", shell_output("#{bin}/vspcli list")

    # The compatibility mode parses a mutating verb and rejects it before any change:
    # `reconcile` without a target is a usage error (exit 4).
    assert_match "specify --profile <name> or --all",
                 shell_output("#{bin}/vspcli reconcile 2>&1", 4)

    assert_match "reconcile", shell_output("#{bin}/vspcli completions bash")
  end
end
