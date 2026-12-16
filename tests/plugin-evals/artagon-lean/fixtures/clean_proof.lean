/- Block comment mentioning sorry, admit, @[implemented_by], unsafe must not false-positive. -/
-- Line comment mentioning axiom and native_decide must not false-positive.
theorem add_comm_nat (a b : Nat) : a + b = b + a :=
  Nat.add_comm a b
