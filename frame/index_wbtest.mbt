///|
test "GS-010 row-major first and last slots at the pixel limit" {
  // The independent Int64 calculation is exact for products of positive Int32s.
  for (width, height) in [(1, 1), (1, 4194304), (4194304, 1), (2048, 2048)] {
    let length = checked_area(width, height)
    assert_eq(length.to_int64(), width.to_int64() * height.to_int64())
    assert_eq(pixel_at(0, width), (0, 0))
    let (row, column) = pixel_at(length - 1, width)
    assert_eq((row, column), (height - 1, width - 1))
    let row_start = row.to_int64() * width.to_int64()
    assert_eq(row_start + width.to_int64(), length.to_int64())
    assert_eq(row_start + column.to_int64(), length.to_int64() - 1)
  }
}

///|
test "GS-010 1 by 1 witnesses reject an added offset and an inclusive row bound" {
  let length = checked_area(1, 1)
  let (row, column) = pixel_at(0, 1)
  assert_eq(row * 1 + column, 0)
  assert_eq(row * 1 + (column + 1), length)
  let inclusive_row = 1
  assert_eq(inclusive_row * 1 + column, length)
}

///|
test "GS-010 mathematical area overflow precedes the resource check" {
  let width = 65536
  let height = 65537
  assert_eq(width.to_int64() * height.to_int64(), 4295032832L)
  // Multiplying these operands in Int32 first would appear to fit the budget.
  assert_eq(width * height, 65536)
  try checked_area(width, height) catch {
    AreaOverflow => ()
    err => raise err
  } noraise {
    _ => fail("accepted an area after Int32 wraparound")
  }
  try checked_area(2048, 2049) catch {
    PixelLimit => ()
    err => raise err
  } noraise {
    _ => fail("accepted one extra row above the pixel budget")
  }
}
