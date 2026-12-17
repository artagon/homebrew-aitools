---
name: mlflow
kind: formula
domain: evaluation-observability
sub_domain: Observability
order: 40
upstream_label: mlflow/mlflow
upstream_url: https://github.com/mlflow/mlflow
license: Apache-2.0
binaries: "`mlflow` (`mcp run`, `skills`), `mlflow-codex`, `mlflow-claude-code`, `pkgshare/skills`"
mcp_order: 290
mcp_transport: stdio
mcp_entrypoint: "`\"$PREFIX/opt/mlflow/bin/mlflow\" mcp run`"
mcp_notes: "Set `MLFLOW_TRACKING_URI` (e.g. `http://127.0.0.1:5000` or `sqlite:///mlflow.db`)"
pkgshare_order: 190
pkgshare_assets: "`skills/mlflow-*` (evaluation, trace analysis, instrumentation, onboarding)"
pkgshare_activation: "`mlflow skills list` or symlink from `share/mlflow/skills`"
---

# `mlflow` (`artagon/aitools/mlflow`)

Source Yarn 4 React UI + TypeScript agent CLIs + `uv` `mlflow[mcp]`; exports `MLFLOW_DISABLE_TELEMETRY=true` and `DO_NOT_TRACK=true`

```sh
brew install artagon/aitools/mlflow
```
