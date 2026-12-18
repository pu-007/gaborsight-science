///|
/// The side where the two white gaps reach the edge of the reference square.
#derive(Eq, Debug)
pub(all) enum Opening {
  Right
  Down
  Left
  Up
}

///|
/// Invalid sampling requests retain the offending scale or pixel indices.
#derive(Eq, Debug)
pub(all) suberror MaskError {
  InvalidScale(Int32)
  OutOfBounds(row~ : Int32, column~ : Int32)
}

///|
/// Return the next opening after a clockwise 90° turn in image coordinates.
declare pub fn Opening::clockwise(self : Opening) -> Opening

///|
/// Query the stroke at pixel center (column + 0.5, row + 0.5) from the
/// top-left corner, x right, y down. No state changes or antialiasing.
/// Each stroke and gap is k = pixels_per_cell pixels wide in a 5k square.
/// InvalidScale if k is outside 1..=429496729 (side must fit Int32), then
/// OutOfBounds if either zero-based pixel index is outside [0, 5k).
declare pub fn Opening::foreground(
  self : Opening,
  row~ : Int32,
  column~ : Int32,
  pixels_per_cell~ : Int32 = 1,
) -> Bool raise MaskError
