---- MODULE EmptyInit ----
EXTENDS Naturals
VARIABLE x

\* Vacuous empty Init: generates 0 distinct initial states.
Init == x \in {}
Next == x' = x
Inv == x = 999
====
