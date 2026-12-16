-- Clean static syntax so the #print axioms allowlist check specifically catches extra axioms.
theorem add_comm_nat (a b : Nat) : a + b = b + a :=
  Nat.add_comm a b
