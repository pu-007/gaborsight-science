///|
test "encode relative light once and distinguish an encoded half" {
  let encoded = @photometry.LinearLight::new(0.5).encode()
  assert_eq(@quantization.gray8(encoded, mode=Nearest).to_int(), 188)
  let half = @photometry.Srgb::new(0.5)
  assert_eq(@quantization.gray8(half, mode=Nearest).to_int(), 128)
  let mut bright = 0
  for y in 0..<4 {
    for x in 0..<4 {
      let code = @quantization.gray8(half, mode=Bayer4(x~, y~)).to_int()
      assert_eq(code, if (x + y) % 2 == 0 { 128 } else { 127 })
      if code == 128 {
        bright += 1
      }
    }
  }
  assert_eq(bright, 8)
}

///|
test "a rounded product can hide the low side of a threshold" {
  // Fraction.from_float(1/510) * 255 = 1/2 - 2^-57.
  let below = @photometry.Srgb::new(1.0 / 510.0)
  assert_eq(below.value * 255.0, 0.5)
  assert_eq(@quantization.gray8(below, mode=Nearest).to_int(), 0)
  let above = @photometry.Srgb::new(
    (below.value.reinterpret_as_int64() + 1L).reinterpret_as_double(),
  )
  assert_eq(@quantization.gray8(above, mode=Nearest).to_int(), 1)
}

///|
test "every level, rounded midpoint and both neighbors" {
  for i in 0..<=255 {
    let s = @photometry.Srgb::new(i.to_double() / 255.0)
    assert_eq(@quantization.gray8(s, mode=Nearest).to_int(), i)
    for y in 0..<4 {
      for x in 0..<4 {
        assert_eq(@quantization.gray8(s, mode=Bayer4(x~, y~)).to_int(), i)
      }
    }
    if i < 255 {
      let bits = ((i.to_double() + 0.5) / 255.0).reinterpret_as_int64()
      // For these normal inputs, s = significand / 2^shift. Compare
      // 255s with i+1/2 using integers only. Both sides fit in 62 bits.
      let hidden = 1L << 52
      let significand = hidden | (bits & (hidden - 1L))
      let shift = 1023 + 52 - (bits >> 52).to_int()
      let up = 255L * significand >= (2 * i + 1).to_int64() << (shift - 1)
      let midpoint = @photometry.Srgb::new(bits.reinterpret_as_double())
      assert_eq(
        @quantization.gray8(midpoint, mode=Nearest).to_int(),
        if up {
          i + 1
        } else {
          i
        },
      )
      for (delta, expected) in [(-1L, i), (1L, i + 1)] {
        let v = @photometry.Srgb::new((bits + delta).reinterpret_as_double())
        assert_eq(@quantization.gray8(v, mode=Nearest).to_int(), expected)
      }
    }
  }
}

///|
test "each rank rises at its exact odd thirty-second" {
  // Inverse ordering (x,y) of the published matrix. s=1-(2k+1)/32
  // gives 255s = 255-8*(2k+1) + (2k+1)/32 exactly.
  let order = [
    (0, 0),
    (2, 2),
    (2, 0),
    (0, 2),
    (1, 1),
    (3, 3),
    (3, 1),
    (1, 3),
    (1, 0),
    (3, 2),
    (3, 0),
    (1, 2),
    (0, 1),
    (2, 3),
    (2, 1),
    (0, 3),
  ]
  for k in 0..<16 {
    let odd = 2 * k + 1
    let s = @photometry.Srgb::new(1.0 - odd.to_double() / 32.0)
    for rank, (x, y) in order {
      let code = @quantization.gray8(s, mode=Bayer4(x~, y~)).to_int()
      assert_eq(code, 255 - 8 * odd + (if rank <= k { 1 } else { 0 }))
    }
  }
}

///|
test "absolute coordinates survive reverse crop traversal and four pixel shifts" {
  let s = @photometry.Srgb::new(0.4375)
  let frame = []
  for y in 0..<10 {
    for x in 0..<12 {
      frame.push(@quantization.gray8(s, mode=Bayer4(x~, y~)))
    }
  }
  for i in 0..<35 {
    let x = 3 + (34 - i) % 7
    let y = 1 + (34 - i) / 7
    let expected = frame[y * 12 + x]
    assert_eq(@quantization.gray8(s, mode=Bayer4(x~, y~)), expected)
    assert_eq(@quantization.gray8(s, mode=Bayer4(x=x + 4, y~)), expected)
    assert_eq(@quantization.gray8(s, mode=Bayer4(x~, y=y + 4)), expected)
  }
}

///|
test "index limits and negative coordinate diagnostics" {
  let s = @photometry.Srgb::new(0.5)
  assert_eq(
    @quantization.gray8(s, mode=Bayer4(x=2147483647, y=2147483647)).to_int(),
    128,
  )
  for (x, y) in [(-1, 0), (0, -1), (-2147483648, -5)] {
    try @quantization.gray8(s, mode=Bayer4(x~, y~)) catch {
      NegativePixel(x=a, y=b) => {
        assert_eq(a, x)
        assert_eq(b, y)
      }
    } noraise {
      _ => fail("accepted negative index")
    }
  }
}
