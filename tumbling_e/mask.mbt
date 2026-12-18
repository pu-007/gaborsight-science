///|
/// Return the opening after one clockwise quarter turn, without changing self.
pub fn Opening::clockwise(self : Opening) -> Opening {
  match self {
    Right => Down
    Down => Left
    Left => Up
    Up => Right
  }
}

///|
/// True for a stroke and false for a gap. Sample the pixel center at
/// (column + 0.5, row + 0.5) from the upper left, rightward and downward.
/// The square is 5k pixels across with k pixels per cell (default 1).
/// Raises InvalidScale unless 1 <= k <= 429496729, then OutOfBounds
/// unless both indices are in [0, 5k). This query is stateless.
///
/// ```mbt check
/// test {
///   assert_true(@tumbling_e.Right.foreground(row=1, column=0))
///   assert_false(@tumbling_e.Right.foreground(row=1, column=4))
///   assert_eq(@tumbling_e.Right.clockwise(), Down)
/// }
/// ```
pub fn Opening::foreground(
  self : Opening,
  row~ : Int32,
  column~ : Int32,
  pixels_per_cell~ : Int32 = 1,
) -> Bool raise MaskError {
  let k = pixels_per_cell
  guard k > 0 && k <= 2147483647 / 5 else { raise InvalidScale(k) }
  let side = 5 * k
  guard row >= 0 && row < side && column >= 0 && column < side else {
    raise OutOfBounds(row~, column~)
  }
  // With integer cell widths no pixel center lies on a cell edge.
  let r = row / k
  let c = column / k
  match self {
    Right => c == 0 || r % 2 == 0
    Down => r == 0 || c % 2 == 0
    Left => c == 4 || r % 2 == 0
    Up => r == 4 || c % 2 == 0
  }
}
