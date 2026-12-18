///|
// One row per uniform tile: source, s, scaled s (binary64), nearest,
// then 16 Bayer outputs from the top left in row-major order.
fn tile(source : String, s : @photometry.Srgb) -> Unit raise {
  let line = StringBuilder()
  let nearest = @quant.gray8(s, mode=Nearest)
  line <+ "\{source} \{s.value} \{s.value * 255.0} \{nearest}"
  for y in 0..<4 {
    for x in 0..<4 {
      let code = @quant.gray8(s, mode=Bayer4(x~, y~))
      line <+ " \{code}"
    }
  }
  println(line)
}

///|
fn boundary(source : String, code : Double) -> Unit raise {
  let bits = (code / 255.0).reinterpret_as_int64()
  for delta in [-1L, 0L, 1L] {
    tile(source, @photometry.Srgb::new((bits + delta).reinterpret_as_double()))
  }
}

///|
fn main {
  let light = @photometry.LinearLight::new(0.5)
  tile("L=\{light.value}", light.encode())
  for i in 0..<=255 {
    tile("level", @photometry.Srgb::new(i.to_double() / 255.0))
  }
  for i in 0..<255 {
    boundary("half", i.to_double() + 0.5)
    for k in 0..<16 {
      boundary("bayer", i.to_double() + (k.to_double() + 0.5) / 16.0)
    }
  }
  // Render at absolute coordinates. The ramp includes both endpoints.
  for field in ["gray", "ramp"] {
    for y in 0..<24 {
      for x in 0..<=128 {
        let value = if field == "gray" { 0.4375 } else { x.to_double() / 128.0 }
        let s = @photometry.Srgb::new(value)
        let nearest = @quant.gray8(s, mode=Nearest)
        let ordered = @quant.gray8(s, mode=Bayer4(x~, y~))
        println(
          "\{field} \{x} \{y} \{value} \{value * 255.0} \{nearest} \{ordered}",
        )
      }
    }
  }
}
