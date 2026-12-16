# `artagon-dafny` Evaluation & Negative-Control Suite

Offline-first routing/behavior evals (`evals.json`, `trigger-evals.json`) and
deterministic negative-control `.dfy` fixtures verifying `dafny-doctor.sh` and
`dafny-audit.sh` across macOS `/bin/bash` 3.2 and Bash 5+.

## Run

```bash
/bin/bash tests/plugin-evals/artagon-dafny/run-negative-controls.sh
/opt/homebrew/bin/bash tests/plugin-evals/artagon-dafny/run-negative-controls.sh
```

Pass `--live` to additionally run the clean and negative-control fixtures
against a host-installed `dafny` binary when present on `PATH`.
