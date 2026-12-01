class Tgrep < Formula
  desc "Trigram-indexed grep for fast regex search in large codebases"
  homepage "https://github.com/microsoft/tgrep"
  license "MIT"

  livecheck do
    url :stable
    strategy :github_latest
  end

  bottle do
    root_url "https://github.com/artagon/homebrew-aitools/releases/download/tgrep-1.2.9"
    sha256 cellar: :any_skip_relocation, arm64_tahoe:  "b4177e9b6b04240b23c29d3ba571ee435d037d719855cc24b52cf7ff3bd93a10"
    sha256 cellar: :any_skip_relocation, arm64_linux:  "fcd9586c940df7cb0a869b60f8f2daec1d3c22f0f8edc1d418c760262620ee8d"
    sha256 cellar: :any_skip_relocation, x86_64_linux: "aa3e24c31abc424fb9beee3f51c7dccfe605916785bf9fc86bd861f06cf1d607"
  end

  on_macos do
    on_arm do
      url "https://github.com/microsoft/tgrep/releases/download/v1.2.10/tgrep-v1.2.10-aarch64-apple-darwin.tar.gz"
      sha256 "581a35eec469bcac65a5098bc2dcd707c3d8356c5afd6b4aca12752b90b8fc8f"
    end
    on_intel do
      url "https://github.com/microsoft/tgrep/releases/download/v1.2.10/tgrep-v1.2.10-x86_64-apple-darwin.tar.gz"
      sha256 "48150a5e4c608cc7abdaefa10bcb93a86fed3af920ef225574753a584fe2275b"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/microsoft/tgrep/releases/download/v1.2.10/tgrep-v1.2.10-aarch64-unknown-linux-musl.tar.gz"
      sha256 "9923b9ba3e7000946d28783c1f554138d3025d49a8e11199412a77d8fb623cbd"
    end
    on_intel do
      url "https://github.com/microsoft/tgrep/releases/download/v1.2.10/tgrep-v1.2.10-x86_64-unknown-linux-musl.tar.gz"
      sha256 "aa9f304bbd2446af0bb3de8eb73d748b1b87688fdd0e10871128540410ac8fb5"
    end
  end

  def install
    bin.install "tgrep"
    doc.install "README.md"
  end

  def caveats
    <<~EOS
      To build a trigram index for a repository:
        tgrep index .

      To run a search server in the background:
        tgrep serve . &

      To check index and server status:
        tgrep status .

      For AI coding agent guidelines, see:
        https://github.com/microsoft/tgrep/blob/main/AGENTS.md
    EOS
  end

  test do
    assert_match "tgrep #{version}", shell_output("#{bin}/tgrep --version")

    (testpath/"src/main.rs").write <<~EOS
      fn greet(name: &str) -> String {
          format!("Hello, {}!", name)
      }

      fn main() {
          println!("{}", greet("tgrep"));
      }
    EOS

    assert_path_exists doc/"README.md"

    # Test direct scan without index
    assert_match "Hello, {}!", shell_output("#{bin}/tgrep --no-index 'Hello' #{testpath}/src")

    # Test building trigram index and querying through index
    system bin/"tgrep", "index", testpath/"src"
    assert_path_exists testpath/"src/.tgrep"

    status_output = shell_output("#{bin}/tgrep status #{testpath}/src")
    assert_match "Trigrams:", status_output
    assert_match "Hidden coverage: complete", status_output

    search_output = shell_output("#{bin}/tgrep 'greet' #{testpath}/src")
    assert_match "greet(name: &str)", search_output
    assert_match "println!(\"{}\", greet(\"tgrep\"))", search_output
  end
end
