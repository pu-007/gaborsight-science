///|
pub fn ContrastPair::new(
  reference~ : Double,
  relative_increment~ : Double,
) -> ContrastPair raise ContrastPairError {
  guard reference.is_finite() && reference > 0 && reference <= 1 else {
    raise InvalidReference
  }
  guard relative_increment.is_finite() && relative_increment > 0 else {
    raise InvalidRelativeIncrement
  }
  let factor = 1.0 + relative_increment
  let high = reference * factor
  guard high <= 1 else { raise HighContrastOutOfRange }
  let low = reference / factor
  guard low > 0 && low < reference && high > reference else {
    raise UnrepresentablePair
  }
  { low, high, }
}
