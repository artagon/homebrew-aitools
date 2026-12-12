class Gopls < Formula
  desc "Official Go language server and stdio MCP server"
  homepage "https://go.dev/gopls/"
  url "https://github.com/golang/tools/archive/refs/tags/gopls/v0.25.0.tar.gz"
  sha256 "088e0a4abd3a07eaa675e5ef12443781178bb58262545cbb9557d9e0b3aa6477"
  license "BSD-3-Clause"

  livecheck do
    url :stable
    regex(%r{^gopls/v?(\d+(?:\.\d+)+)$}i)
    strategy :git
  end

  bottle do
    root_url "https://github.com/artagon/homebrew-aitools/releases/download/gopls-0.25.0"
    sha256 cellar: :any_skip_relocation, arm64_tahoe:  "68584b86b7ef6315b3e2792ad7a9e5542519dd2709805c8cbb667f6d67800481"
    sha256 cellar: :any_skip_relocation, arm64_linux:  "7ea6ba3ec69544971ce8fbafdff8af39e695a7fb1102e156202fb17362f69ccf"
    sha256 cellar: :any,                 x86_64_linux: "8e72c3d8a83ba89a0723ad28b2b9a6b3e61be9c51e871c24cd2400654f72ad06"
  end

  depends_on "go"

  deny_network_access!

  def fetch
    system "go", "mod", "download", "-C", "gopls"
  end

  def install
    cd "gopls" do
      inreplace "main.go" do |s|
        s.gsub! %Q(\t"golang.org/x/telemetry"\n), ""
        s.gsub!(/\ttelemetry\.Start\(telemetry\.Config\{[\s\S]*?\n\t\}\)\n\n/, "")
      end
      system "go", "build", *std_go_args(ldflags: "-X main.version=v#{version}")
    end
  end

  def caveats
    <<~EOS
      Run #{opt_bin}/gopls for stdio LSP or #{opt_bin}/gopls mcp for stdio MCP.
      MCP rename returns an edit diff for review.

      Upgrade with:
        brew upgrade artagon/aitools/gopls
    EOS
  end

  test do
    require "open3"

    assert_match version.to_s, shell_output("#{bin}/gopls version")
    api = JSON.parse(shell_output("#{bin}/gopls api-json"))
    assert_includes api.fetch("Options").fetch("User").map { |option| option["Name"] }, "buildFlags"

    request = { jsonrpc: "2.0", id: 1, method: "initialize",
                params: { protocolVersion: "2025-06-18", capabilities: {},
                          clientInfo: { name: "homebrew", version: "1" } } }
    Open3.popen3(bin/"gopls", "mcp") do |input, output, _err, proc|
      input.puts request.to_json
      input.flush
      assert_equal "gopls", JSON.parse(output.readline).dig("result", "serverInfo", "name")
    ensure
      Process.kill("TERM", proc.pid) if proc.alive?
    end
  end
end
