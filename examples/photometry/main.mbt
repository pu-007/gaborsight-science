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
    Underflow => println("\{prefix} underflow")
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
  // At b = n * 2^-1074, a factor of 1/(2n) is the tie with zero.
  for n in [1L, 2L, 1024L, 4294967296L, 4503599627370496L] {
    let b = n.reinterpret_as_double()
    let tie = (1.0 - 0.5 / n.to_double()).reinterpret_as_int64()
    for offset in [-1L, 0L, 1L] {
      let x = (tie + offset).reinterpret_as_double()
      modulation(b, x, -1.0)
      modulation(b, 1.0, -x)
    }
  }
  modulation(1L.reinterpret_as_double(), 0.6666666666666666, -0.75)
  modulation(
    193L.reinterpret_as_double(),
    0.9987029831387808,
    -0.9987046632124352,
  )
  modulation(193L.reinterpret_as_double(), 1.0, -1.0)
  modulation(
    4503599627370497L.reinterpret_as_double(),
    0.9999999999999999,
    -1.0,
  )
  for high in 1..<=16 {
    for low in 0..<=high {
      let minimum = @photo.LinearLight::new(low.to_double() / 16.0)
      let maximum = @photo.LinearLight::new(high.to_double() / 16.0)
      let measured = @photo.michelson(minimum~, maximum~)
      println("michelson \{minimum.value} \{maximum.value} \{measured}")
    }
  }
}
