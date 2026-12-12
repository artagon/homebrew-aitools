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
