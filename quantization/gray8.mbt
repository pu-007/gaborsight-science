///|
let bayer : FixedArray[Int32] = [
  0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5,
]

///|
/// Convert a checked sRGB channel to one byte without modifying state.
/// Nearest rounds half up. Bayer4 compares against (rank + 0.5) / 16,
/// rounding up on equality. Supply absolute pixel indices from the top
/// left (+x right, +y down). A negative index raises NegativePixel.
pub fn gray8(
  s : @photometry.Srgb,
  mode~ : Mode,
) -> Byte raise QuantizationError {
  let threshold = match mode {
    Nearest => 0.5
    Bayer4(x~, y~) => {
      guard x >= 0 && y >= 0 else { raise NegativePixel(x~, y~) }
      let rank = bayer[y % 4 * 4 + x % 4]
      (rank.to_double() + 0.5) / 16.0
    }
  }
  let lower = (s.value * 255.0).to_int()
  // Compare 255s >= lower + threshold without rounding a near tie to
  // equality. Scaling by 256 is exact and subtraction is exact near the
  // boundary (Sterbenz). A product rounded up to an integer already has
  // the correct output: the largest threshold is 1/32 below that integer.
  if s.value * 256.0 - (lower.to_double() + threshold) >= s.value {
    (lower + 1).to_byte()
  } else {
    lower.to_byte()
  }
}
