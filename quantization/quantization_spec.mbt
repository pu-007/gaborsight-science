///|
/// Nearest rounds half up. Bayer4 takes absolute buffer pixel indices
/// in [0, 2147483647], starting at the top left, x right and y down.
pub(all) enum Mode {
  Nearest
  Bayer4(x~ : Int32, y~ : Int32)
}

///|
/// Both supplied indices are preserved when either is negative.
pub(all) suberror QuantizationError {
  NegativePixel(x~ : Int32, y~ : Int32)
}

///|
/// Quantize one checked sRGB channel to [0, 255]. Compare the exact
/// binary64 input scaled by 255 against the threshold, ties upward.
declare pub fn gray8(
  s : @photometry.Srgb,
  mode~ : Mode,
) -> Byte raise QuantizationError
