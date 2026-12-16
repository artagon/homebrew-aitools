---- MODULE TautologyMutant ----
EXTENDS Naturals
VARIABLE x

\* Weakened tautological invariant Inv == TRUE passes even when x grows beyond 2.
Init == x = 0
Next == x' = IF x < 5 THEN x + 1 ELSE 0
Inv == TRUE
====
