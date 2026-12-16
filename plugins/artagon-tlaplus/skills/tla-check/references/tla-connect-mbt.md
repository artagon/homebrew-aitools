# Model-Based Testing with `tla-connect` & ITF Traces

Connect verified TLA+ / Quint specifications to real implementations without
hand-writing brittle scenario scripts.

## 1. Trace Generation Pipeline

1. **Symbolic / randomized trace synthesis (Informal Trace Format, ITF JSON):**
   - **Apalache:** `apalache-mc simulate --init=Init --next=Next --max-run=10 --length=20 Spec.tla`
     (emits `.itf.json` traces for each simulated execution).
   - **Native `manyan`:** `manyan -symbolic Spec.tla` emits ITF-compatible
     bounded traces without requiring a JVM.
   - **JVM TLC:** `tlc -cleanup -dumpTrace json trace.json -config Spec.cfg Spec.tla`
     exports concrete counterexample traces in JSON.
   - **Quint interop:** Quint (`v0.35.0`) exports TLA+ and JSON IR consumed by
     Apalache (`loadSpec`) and produces `.itf.json` simulator traces.
2. **Driver adapters (`tla-connect`):**
   - Rust: `sig-id/tla-connect-rs`
   - Elixir: `sig-id/tla-connect-elixir`
   - JavaScript / TypeScript: `sig-id/tla-connect-js`

## 2. Adapter Discipline & Anti-Vacuity Checks

- **State projection function:** Map concrete implementation state to abstract
  TLA+ state variables deterministically after every action step, asserting
  exact equality against the ITF trace state.
- **Action dispatch completeness:** Verify every modeled TLA+ action label is
  exercised at least once across the generated trace corpus (no dead action
  branches silently ignored by the driver).
- **Deterministic replay:** Pin RNG seeds (`-seed` in TLC, `--seed` in Quint /
  Apalache) and archive failing `.itf.json` traces as regression tests.
- **Untouched implementation replay:** When a trace reveals a divergence,
  reproduce it against the unmodified implementation before accepting a bug
  report.
