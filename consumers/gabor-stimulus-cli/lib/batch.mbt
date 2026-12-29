///|
pub(all) struct BatchItem {
  file_name : String
  spec : RenderSpec
}

///|
fn zero_pad(value : Int32, width : Int32) -> String {
  let mut text = "\{value}"
  while text.length() < width {
    text = "0" + text
  }
  text
}

///|
fn require_axis(name : String, values : Array[Double]) -> Unit raise CliError {
  if values.length() == 0 {
    raise InvalidArgument("\{name} needs at least one value")
  }
  for value in values {
    require_finite(name, value)
  }
}

///|
/// Expand a sweep in deterministic frequency -> direction -> phase -> contrast
/// order over a single-target base specification. Every item gets a stable
/// zero-padded filename and keeps the display, size, envelope and format of
/// the base specification.
pub fn expand_batch(
  base : RenderSpec,
  frequencies : Array[Double],
  directions : Array[Double],
  phases : Array[Double],
  contrasts : Array[Double],
) -> Array[BatchItem] raise CliError {
  validate_render_spec(base)
  if base.targets.length() != 1 {
    raise InvalidArgument(
      "batch sweep requires a base specification with one target",
    )
  }
  require_axis("frequencies", frequencies)
  require_axis("directions", directions)
  require_axis("phases", phases)
  require_axis("contrasts", contrasts)
  for contrast in contrasts {
    require_contrast("contrasts", contrast)
  }
  let count = frequencies.length().to_int64() *
    directions.length().to_int64() *
    phases.length().to_int64() *
    contrasts.length().to_int64()
  if count > 4096L {
    raise InvalidArgument(
      "batch would produce \{count} files; the limit is 4096 per invocation",
    )
  }
  let template = base.targets[0]
  let extension = base.format.extension()
  let items : Array[BatchItem] = []
  let mut index = 0
  for frequency in frequencies {
    for direction in directions {
      for phase in phases {
        for contrast in contrasts {
          let target : TargetSpec = {
            ..template,
            frequency_cpd: frequency,
            direction_deg: direction,
            phase_deg: phase,
            contrast,
          }
          let spec : RenderSpec = { ..base, targets: [target], }
          let file_name = "gabor-\{zero_pad(index, 3)}\{extension}"
          items.push({ file_name, spec, })
          index += 1
        }
      }
    }
  }
  items
}
