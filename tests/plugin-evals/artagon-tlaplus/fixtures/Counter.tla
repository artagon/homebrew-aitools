---- MODULE Counter ----
EXTENDS Naturals
VARIABLE x

Init == x = 0
Next == x' = IF x < 2 THEN x + 1 ELSE 0
Inv == x <= 2
====
