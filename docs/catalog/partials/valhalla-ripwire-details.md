<details>
<summary><strong>JDK 28 Valhalla Java syntax (`tree-sitter-java-valhalla`) & Ripwire CLI installer details</strong></summary>

| Syntax | Example | Specification |
| :--- | :--- | :--- |
| Value classes and value records | `value record Point(int x, int y) {}` | JEP 401 (preview) |
| Statements before `super(...)` and `this(...)` | `this.x = x; super();` | JEP 513 |
| Module imports | `import module java.base;` | JEP 511 |
| Qualified record patterns | `o instanceof Shape.Circle(int r)` | JEP 440 |
| Annotations before a varargs ellipsis | `Object @Nullable ... rest` | JLS 8.4.1 |

Opt-in Ripwire skill and hook activation (`ripwire-agent-install` / [`scripts/install-agent-skills.sh`](scripts/install-agent-skills.sh)):

```sh
ripwire-agent-install --list                                        # inspect detected CLIs (no writes)
ripwire-agent-install --claude --codex --agy --opencode --gemini --qwen  # install skills only
ripwire-agent-install --claude --hook                               # explicitly register Claude hooks
"$(brew --prefix artagon/aitools/ripwire)/share/ripwire/skills/install.sh" --uninstall --target ~/.claude/skills
```

</details>
