///|
// The spine is opposite the opening. The three arms span bands 0, 2, 4.
// Each mask is specified independently in top-to-bottom order, exact bits.
fn reference(opening : @tumbling_e.Opening) -> Array[String] {
  match opening {
    Right => ["11111", "10000", "11111", "10000", "11111"]
    Down => ["11111", "10101", "10101", "10101", "10101"]
    Left => ["11111", "00001", "11111", "00001", "11111"]
    Up => ["10101", "10101", "10101", "10101", "11111"]
  }
}

///|
test "independent masks have 17 cells and preserve one-fifth widths at integer scales" {
  for opening in [@tumbling_e.Right, Down, Left, Up] {
    let expected = reference(opening)
    for k in [1, 2, 3, 8] {
      let mut count = 0
      for row in 0..<(5 * k) {
        for column in 0..<(5 * k) {
          let bit = opening.foreground(row~, column~, pixels_per_cell=k)
          assert_eq(
            bit,
            expected[row / k][column / k] == '1',
            msg="\{Repr(opening)} k=\{k} row=\{row} column=\{column}",
          )
          if bit {
            count += 1
          }
        }
      }
      assert_eq(count, 17 * k * k)
    }
  }
}

///|
test "clockwise turns move each cell and restore every starting opening" {
  for start in [@tumbling_e.Right, Down, Left, Up] {
    let mut opening = start
    for _ in 0..<4 {
      let next = opening.clockwise()
      for row in 0..<5 {
        for column in 0..<5 {
          assert_eq(
            next.foreground(row=column, column=4 - row),
            opening.foreground(row~, column~),
          )
        }
      }
      opening = next
    }
    assert_eq(opening, start)
  }
}

///|
test "reject pixels beyond all four edges and invalid scales before sampling" {
  for (row, column) in [(-1, 0), (0, -1), (10, 9), (9, 10)] {
    try @tumbling_e.Up.foreground(row~, column~, pixels_per_cell=2) catch {
      err => assert_eq(err, @tumbling_e.OutOfBounds(row~, column~))
    } noraise {
      _ => fail("accepted out-of-bounds pixel")
    }
  }
  for k in [-1, 0, 429496730, 2147483647] {
    try @tumbling_e.Down.foreground(row=0, column=0, pixels_per_cell=k) catch {
      err => assert_eq(err, @tumbling_e.InvalidScale(k))
    } noraise {
      _ => fail("accepted invalid scale")
    }
  }
  assert_true(
    @tumbling_e.Left.foreground(
      row=2147483644,
      column=2147483644,
      pixels_per_cell=429496729,
    ),
  )
}
