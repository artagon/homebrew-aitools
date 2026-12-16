---- MODULE SyntaxErr ----
EXTENDS Naturals
VARIABLE x

\* Deliberate syntax error (must NEVER be miscounted as an invariant violation).
Init == x === 0
Next == x' = x
Inv == x <= 2
====
