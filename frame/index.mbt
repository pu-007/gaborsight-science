///|
/// Split the current makei slot into zero-based top-left row and column.
fn pixel_at(
  index : Int32,
  width : Int32,
) -> (Int32, Int32) where {
  proof_require: width > 0 && index >= 0 && index < 4194304,
  proof_ensure: result => row_major(index, width, result),
} {
  (index / width, index % width)
}
