class ValeLs < Formula
  desc "Official Vale language server for prose diagnostics and quick fixes"
  homepage "https://github.com/vale-cli/vale-ls"
  license "MIT"

  livecheck do
    url :homepage
    strategy :github_latest
  end

  bottle do
    root_url "https://github.com/artagon/homebrew-aitools/releases/download/vale-ls-0.6.0"
    sha256 cellar: :any_skip_relocation, arm64_tahoe:  "9a3c697f2dd72f9618fb377fca8b02a6de01de5e6ca604e5c27aeeacdf443094"
    sha256 cellar: :any_skip_relocation, arm64_linux:  "dcacfeb9ba89b90efa25b9d7408b33d4eb6e2c2c6d7edae7b3b44e038961a12e"
    sha256 cellar: :any_skip_relocation, x86_64_linux: "c6fa54914a3314af2bbb9f3e071cd9a8221537ba11396b5b7c83778bfbbe4d25"
  end

  depends_on "artagon/aitools/vale"

  on_macos do
    on_arm do
      url "https://github.com/vale-cli/vale-ls/releases/download/v0.6.2/vale-ls-aarch64-apple-darwin.zip"
      sha256 "85eea22e035a0b2e2aa54dc72a7fa6eca4d7ffd4c57485241f95bd4ce56fd97e"
    end

    on_intel do
      url "https://github.com/vale-cli/vale-ls/releases/download/v0.6.2/vale-ls-x86_64-apple-darwin.zip"
      sha256 "2324412628482f93d8167daff0e940c546753620b08c9c4c5f8e6fefd02d217e"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/vale-cli/vale-ls/releases/download/v0.6.2/vale-ls-aarch64-unknown-linux-gnu.zip"
      sha256 "713608f32e9ce7857e6c580a8a1e32e78f62e23fc24367d6fde4112bb2ad99b7"
    end

    on_intel do
      url "https://github.com/vale-cli/vale-ls/releases/download/v0.6.2/vale-ls-x86_64-unknown-linux-gnu.zip"
      sha256 "2ca3230dea5b113b6bb1547f4c48b6ec1387b16fb947daa46f679522fc1bc3fe"
    end
  end

  resource "license-source" do
    url "https://github.com/vale-cli/vale-ls/archive/refs/tags/v0.6.2.tar.gz"
    sha256 "6bbc5fb2628106eaad6fa4930698ac349341333559ef960317c46f2fbec70bc6"
  end

  deny_network_access!

  def install
    libexec.install "vale-ls"
    chmod 0755, libexec/"vale-ls"
    vale = formula_opt_bin("artagon/aitools/vale")/"vale"
    (bin/"vale-ls").write_env_script libexec/"vale-ls", %Q(--vale-binary "#{vale}"), {}
    resource("license-source").stage { prefix.install "LICENSE" }
  end

  def caveats
    <<~EOS
      Run #{opt_bin}/vale-ls for stdio LSP. The launcher uses the Vale binary
      managed by Homebrew. For offline startup, set the client's installVale
      and syncOnStartup options to false.

      Upgrade with:
        brew upgrade artagon/aitools/vale-ls
    EOS
  end

  test do
    require "json"
    require "open3"
    require "timeout"
    require "uri"

    assert_equal "vale-ls #{version}", shell_output("#{bin}/vale-ls --version").strip
    assert_path_exists prefix/"LICENSE"

    ENV["HOME"] = testpath.to_s
    ENV["XDG_DATA_HOME"] = (testpath/"data").to_s
    # A PATH lookup would run this stub instead of the tap's Vale.
    (testpath/"shadow-bin/vale").write "#!/bin/sh\nexit 1\n"
    chmod 0755, testpath/"shadow-bin/vale"
    ENV.prepend_path "PATH", testpath/"shadow-bin"

    (testpath/".vale.ini").write <<~INI
      StylesPath = styles

      [*.md]
      BasedOnStyles = Fixture
    INI
    (testpath/"styles/Fixture").mkpath
    (testpath/"styles/Fixture/Term.yml").write <<~YAML
      extends: existence
      message: Replace the fixture word.
      level: error
      tokens:
        - flurb
    YAML
    text = "Please flurb this fixture.\n"
    document = testpath/"sample.md"
    document.write text
    uri = "file://#{URI::DEFAULT_PARSER.escape(document.realpath.to_s)}"

    Open3.popen3((bin/"vale-ls").to_s, chdir: testpath.to_s) do |input, output, _err, process|
      send_message = lambda do |message|
        payload = message.merge(jsonrpc: "2.0").to_json
        input.write "Content-Length: #{payload.bytesize}\r\n\r\n#{payload}"
        input.flush
      end
      read_until = lambda do |&matches|
        loop do
          headers = {}
          loop do
            line = output.readline.strip
            break if line.empty?

            key, value = line.split(":", 2)
            headers[key.downcase] = value
          end
          message = JSON.parse(output.read(Integer(headers.fetch("content-length"))))
          break message if matches.call(message)
        end
      end

      Timeout.timeout(20) do
        options = { noGlobal: true, installVale: false, syncOnStartup: false }
        send_message.call(id: 1, method: "initialize",
                          params: { capabilities: {}, initializationOptions: options })
        initialized = read_until.call { |message| message["id"] == 1 }
        assert_kind_of Hash, initialized.dig("result", "capabilities")
        send_message.call(method: "initialized", params: {})
        send_message.call(method: "textDocument/didOpen",
                          params: { textDocument: { uri:, languageId: "markdown", version: 1, text: } })
        report = read_until.call do |message|
          message["method"] == "textDocument/publishDiagnostics" && message.dig("params", "uri") == uri
        end
        assert_includes report.dig("params", "diagnostics").map { |diagnostic| diagnostic["code"] }, "Fixture.Term"
        send_message.call(id: 2, method: "shutdown")
        assert_nil read_until.call { |message| message["id"] == 2 }["error"]
        send_message.call(method: "exit")
        assert_predicate process.value, :success?
      end
    ensure
      Process.kill("TERM", process.pid) if process.alive?
    end
  end
end
