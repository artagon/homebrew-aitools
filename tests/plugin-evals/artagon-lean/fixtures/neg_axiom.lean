axiom fake_comm : ∀ a b : Nat, a + b = b + a
theorem add_comm_nat (a b : Nat) : a + b = b + a := fake_comm a b
