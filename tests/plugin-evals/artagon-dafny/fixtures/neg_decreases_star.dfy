method BadDecreasesStar(n: nat)
  decreases *
{
  var i := n;
  while i > 0
    decreases *
  {
    i := i;
  }
}
