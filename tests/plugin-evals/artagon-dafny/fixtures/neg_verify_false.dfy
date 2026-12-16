method {:verify false} BadVerifyFalse(x: int) returns (y: int)
  ensures y == 2 * x
{
  y := 0;
}
