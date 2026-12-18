///|
/// Decompose a nonnegative normal binary64 into an integer significand
/// and biased exponent. Zero can share any exponent with a zero significand.
fn parts(value : Double) -> (BigInt, Int32) {
  if value == 0 {
    return (0N, 2047)
  }
  let bits = value.reinterpret_as_int64()
  let significand = (bits & 0xfffffffffffffL) | 0x10000000000000L
  (BigInt::from_int64(significand), (bits >> 52).to_int())
}

///|
/// floor(pi * 2^160), checked independently via Machin's identity.
let pi_floor = 4591442807048218921384805199743311128454155024418N

///|
/// Round the positive ratio times 2^power directly onto the binary64
/// grid. A carry may reach the smallest normal or overflow the top binade.
fn rounded_normal(
  numerator : BigInt,
  denominator : BigInt,
  power : Int32,
) -> Double raise GeometryError {
  let shift = numerator.bit_length() - denominator.bit_length()
  let aligned_num = numerator << (-shift).max(0)
  let aligned_den = denominator << shift.max(0)
  let exponent = power + shift - (if aligned_num < aligned_den { 1 } else { 0 })
  guard exponent >= -1023 && exponent <= 1023 else { raise Unrepresentable }
  let step = (exponent - 52).max(-1074)
  let scaled = aligned_num << (power + shift - step)
  let quotient = scaled / aligned_den
  let twice_remainder = (scaled - quotient * aligned_den) * 2
  let up = twice_remainder > aligned_den ||
    (twice_remainder == aligned_den && (quotient & 1) == 1)
  let rounded = if up { quotient + 1 } else { quotient }
  normal(@math.scalbn(rounded.to_double(), step))
}

///|
/// Fixed-point cos(x) or sin(x)/x for 0 < x < pi/4. The latter avoids
/// losing significant bits when a very small angle meets a large scale.
fn trig_series(square : BigInt, sine~ : Bool) -> BigInt {
  let mut term = 1N << 160
  let mut sum = term
  let mut subtract = true
  let mut index = if sine { 2 } else { 1 }
  while term != 0 {
    term = ((term * square) >> 160) / BigInt::from_int(index * (index + 1))
    sum = if subtract { sum - term } else { sum + term }
    subtract = !subtract
    index += 2
  }
  sum
}

///|
/// Recover the scaled tangent or cotangent from the original binary64
/// inputs. Never form a binary64 trigonometric ratio before scaling.
fn precise_inverse(
  scale : Double,
  reduced_deg : Double,
  reciprocal~ : Bool,
  full_width~ : Bool,
) -> Double raise GeometryError {
  let (angle, angle_exp) = parts(normal(reduced_deg))
  let (mantissa, scale_exp) = parts(scale)
  let rad_num = angle * pi_floor
  let rad_den = 180N << (1075 + 160 - angle_exp)
  guard rad_num << 1075 >= rad_den * ((1N << 53) - 1) else {
    raise Unrepresentable
  }
  let square = ((rad_num * rad_num) << 160) / (rad_den * rad_den)
  let sin = rad_num * trig_series(square, sine=true)
  let cos = rad_den * trig_series(square, sine=false)
  let (num, den) = if reciprocal { (cos, sin) } else { (sin, cos) }
  rounded_normal(
    mantissa * num,
    den,
    scale_exp - 1075 + (if full_width { 1 } else { 0 }),
  )
}
