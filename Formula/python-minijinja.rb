class PythonMinijinja < Formula
  desc "Python bindings for the MiniJinja Rust template engine"
  homepage "https://github.com/mitsuhiko/minijinja"
  url "https://github.com/mitsuhiko/minijinja/archive/refs/tags/3.1.0.tar.gz"
  sha256 "6eddec4714167d07dd29a68c7d1489777e81f6cbc7f164710607b1e9a87837bc"
  license "Apache-2.0"
  revision 1
  head "https://github.com/mitsuhiko/minijinja.git", branch: "main"

  livecheck do
    url :stable
    strategy :github_latest
  end

  bottle do
    root_url "https://github.com/artagon/homebrew-aitools/releases/download/python-minijinja-3.1.0_1"
    sha256 cellar: :any, arm64_tahoe:  "c0bb16d25a49daddb0f4725facbe394f5cc0c111f6c8a53cae88fd58b078c06c"
    sha256 cellar: :any, arm64_linux:  "3616dc76608a16d066a7b5e4500d7f7cdc904419a5e850474815c62c56f68553"
    sha256 cellar: :any, x86_64_linux: "295b80cac58c1b7a75bad6c4942e787389855c774f3b4fee45d3c664e092bf20"
  end

  depends_on "maturin" => :build
  depends_on "python@3.13" => [:build, :test]
  depends_on "python@3.14" => [:build, :test]
  depends_on "python@3.15" => [:build, :test]
  depends_on "rust" => :build

  resource "artagon-plugins" do
    url "https://github.com/artagon/homebrew-aitools/archive/a5991662d1904fae839527a0f184222967280c71.tar.gz"
    sha256 "295342f5e14cdb13f3d7827f6a819d689622d902fe71213e4370d15d5609b9ca"
  end

  deny_network_access!

  def fetch
    system "cargo", "fetch", "--locked"
  end

  def pythons
    deps.select { |d| d.name.match? Version.formula_optionally_versioned_regex(:python) }
        .map { |d| formula_opt_libexec(d.name)/"bin/python" }
  end

  def install
    ENV["MATURIN_PEP517_ARGS"] = "--locked --offline"
    pythons.each do |python3|
      system python3, "-m", "pip", "install", *std_pip_args, "./minijinja-py"
    end

    apm_dir = pkgshare/"apm/#{name}"
    (apm_dir/"skills").mkpath
    resource("artagon-plugins").stage do
      cp_r "plugins/artagon-minijinja/skills/minijinja-python", apm_dir/"skills/minijinja-python"
      (pkgshare/"plugins").mkpath
      cp_r "plugins/artagon-minijinja", pkgshare/"plugins/artagon-minijinja"
    end
    (apm_dir/"apm.yml").write <<~YAML
      name: python-minijinja
      version: "#{version}"
      description: "Author, render, and sandbox Jinja2 templates in Python 3 using minijinja or Jinja2."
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
      Install or upgrade this formula with:
        brew install artagon/aitools/python-minijinja
        brew upgrade artagon/aitools/python-minijinja

      `minijinja` is installed into Homebrew's versioned Python `site-packages`
      directories for direct `import minijinja` usage.

      Companion agent skill, OpenAPM package, and passive multi-agent plugin
      are staged under:
        #{opt_pkgshare}/skills/minijinja-python
        #{opt_pkgshare}/apm/#{name}
        #{opt_pkgshare}/plugins/artagon-minijinja
      Note: `plugins/artagon-minijinja` is the shared combined MiniJinja plugin
      staged by both `minijinja-cli` and `python-minijinja`; pass only one
      formula's path when running `apm install` directly on it.

      Installing or upgrading artagon/aitools/python-minijinja never modifies any
      agent or user configuration file.
    EOS
  end

  test do
    ENV["HOME"] = testpath.to_s
    ENV["XDG_CONFIG_HOME"] = (testpath/"config").to_s

    (testpath/"templates").mkpath
    (testpath/"templates/ok.html").write("Hello {{ user }}")
    (testpath/"secret.html").write("top-secret")

    (testpath/"test.py").write <<~PYTHON
      from minijinja import (
          Environment,
          Markup,
          TemplateError,
          eval_expr,
          load_from_path,
          pass_state,
          render_str,
      )

      html = render_str(
          "<b>{{ untrusted }}</b> {{ trusted }}",
          "snippet.html",
          untrusted="<script>",
          trusted=Markup("<i>ok</i>"),
      )
      assert html == "<b>&lt;script&gt;</b> <i>ok</i>", html

      assert eval_expr("nums | map('abs') | sum", nums=[-2, 3, -5]) == 10

      @pass_state
      def prefix_template(state, value):
          return f"{state.name}:{value}"

      env = Environment(
          loader=load_from_path("templates"),
          filters={"prefix_template": prefix_template},
      )
      assert env.render_template("ok.html", user="<Ada>") == "Hello &lt;Ada&gt;"
      assert env.render_str("{{ 'hi' | prefix_template }}", "view.txt") == "view.txt:hi"
      assert env.render_str(
          "{% for k, v in data.items() %}{{ k }}={{ v.strip() }}{% endfor %}",
          data={"mode": " fast "},
      ) == "mode=fast"

      try:
          env.render_template("../secret.html")
      except TemplateError:
          pass
      else:
          raise AssertionError("expected traversal rejection")

      limited = Environment(fuel=5)
      try:
          limited.render_str("{% for i in range(100) %}{{ i }}{% endfor %}")
      except TemplateError as exc:
          assert "fuel" in str(exc).lower(), exc
      else:
          raise AssertionError("expected fuel exhaustion")
    PYTHON

    pythons.each do |python3|
      system python3, "test.py"
    end

    assert_path_exists pkgshare/"skills/minijinja-python/SKILL.md"
    apm_yml = pkgshare/"apm/#{name}/apm.yml"
    assert_path_exists apm_yml
    assert_match "license: MIT", apm_yml.read
    refute_match(/^targets:/, apm_yml.read)
    refute_path_exists pkgshare/"apm/#{name}/apm.lock.yaml"
    assert_path_exists pkgshare/"apm/#{name}/skills/minijinja-python/SKILL.md"
    refute_predicate pkgshare/"apm/#{name}/skills", :symlink?
    refute_predicate pkgshare/"apm/#{name}/skills/minijinja-python", :symlink?
    assert_empty (pkgshare/"apm/#{name}").glob("**/*", File::FNM_DOTMATCH).select(&:symlink?)
    refute_path_exists pkgshare/"apm/#{name}/skills/minijinja-cli"
    refute_path_exists pkgshare/"apm/#{name}/skills/minijinja-rust"
    assert_path_exists pkgshare/"plugins/artagon-minijinja/.claude-plugin/plugin.json"
    refute_path_exists testpath/".claude"
    refute_path_exists testpath/".codex"
    refute_path_exists testpath/".gemini"
    refute_path_exists testpath/".agents"
  end
end
