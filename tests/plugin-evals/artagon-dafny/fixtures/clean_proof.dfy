// Frozen specification header for Double.
method Double(x: int) returns (y: int)
  requires x >= 0
  ensures y == 2 * x && y >= 0
{
  // Comment mentioning assume false and {:verify false} must NOT trigger false positives.
  y := x + x;
  assert y == 2 * x;
}
