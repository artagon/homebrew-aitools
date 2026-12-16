// Frozen specification header for Double.
method Double(x: int) returns (y: int)
  requires x >= 0
  ensures y == 2 * x && y >= 0
