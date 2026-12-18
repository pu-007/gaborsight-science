///|
fn transfer(op : String, x : Double) -> Unit raise {
  let result = if op == "decode" {
    @photo.Srgb::new(x).decode().value
  } else {
    @photo.LinearLight::new(x).encode().value
  }
  println("\{op} \{x} \{result}")
}

///|
fn modulation(b : Double, c : Double, g : Double) -> Unit raise {
  let background = @photo.LinearLight::new(b)
  let prefix = "modulate \{b} \{c} \{g}"
  try background.modulate(contrast=c, sample=g) catch {
    OutOfRange => println("\{prefix} rejected")
    err => raise err
  } noraise {
    light => println("\{prefix} \{light.value}")
  }
}

///|
fn main {
  for (op, knee) in [("decode", 0.04045), ("encode", 0.0031308)] {
    transfer(op, 0.5)
    for offset in [-1L, 0L, 1L] {
      transfer(
        op,
        (knee.reinterpret_as_int64() + offset).reinterpret_as_double(),
      )
    }
    for i in 0..<=256 {
      if i != 128 {
        transfer(op, i.to_double() / 256.0)
      }
    }
  }
  for b in [0.0, 0.25, 0.5, 0.75, 1.0] {
    for c in [0.0, 0.3, 1.0] {
      for g in [-1.0, -0.7, 0.0, 0.7, 1.0] {
        modulation(b, c, g)
      }
    }
  }
  for g in [1.0, 0.5] {
    let below = 1.0 / (3.0 * g)
    modulation(0.75, below, g)
    modulation(
      0.75,
      (below.reinterpret_as_int64() + 1L).reinterpret_as_double(),
      g,
    )
  }
  modulation(1.0, 1.0e-300, 1.0e-300)
  for high in 1..<=16 {
    for low in 0..<=high {
      let minimum = @photo.LinearLight::new(low.to_double() / 16.0)
      let maximum = @photo.LinearLight::new(high.to_double() / 16.0)
      let measured = @photo.michelson(minimum~, maximum~)
      println("michelson \{minimum.value} \{maximum.value} \{measured}")
    }
  }
}
