---- MODULE Counter ----
EXTENDS Naturals
VARIABLE x

\* Deliberately broken mutant: removes upper bound so x reaches 3 and violates Inv.
Init == x = 0
Next == x' = x + 1
Inv == x <= 2
====
