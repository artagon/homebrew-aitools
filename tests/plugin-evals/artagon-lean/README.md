# `artagon-lean` Evaluation & Negative-Control Suite

Offline-first routing/behavior evals (`evals.json`, `trigger-evals.json`) and
deterministic negative-control `.lean` fixtures verifying `lean-doctor.sh` and
`lean-audit.sh` across macOS `/bin/bash` 3.2 and Bash 5+.

## Run

```bash
/bin/bash tests/plugin-evals/artagon-lean/run-negative-controls.sh
/opt/homebrew/bin/bash tests/plugin-evals/artagon-lean/run-negative-controls.sh
```

Pass `--live` to also run the clean and `#print axioms` negative-control checks
against a host-installed `lean` binary when present on `PATH`.
