///|
fn add_options(
  target : Array[@argparse.OptionArg],
  extra : Array[@argparse.OptionArg],
) -> Unit {
  for item in extra {
    target.push(item)
  }
}

///|
fn image_options() -> Array[@argparse.OptionArg] {
  [
    @argparse.OptionArg(
      "width",
      long="width-px",
      about="output width in pixels [default: 256]",
      default_values=["256"],
    ),
    @argparse.OptionArg(
      "height",
      long="height-px",
      about="output height in pixels [default: 256]",
      default_values=["256"],
    ),
    @argparse.OptionArg(
      "background",
      long="background",
      about="linear background light in [0, 1] [default: 0.5]",
      default_values=["0.5"],
    ),
    @argparse.OptionArg(
      "mode",
      long="mode",
      about="quantization mode: nearest or bayer4 [default: nearest]",
      default_values=["nearest"],
    ),
    @argparse.OptionArg(
      "format",
      long="format",
      about="output format: pgm (P5 header) or gray8 (raw bytes) [default: pgm]",
      default_values=["pgm"],
    ),
    @argparse.OptionArg(
      "reference_mm",
      long="reference-mm",
      about="physical width of the reference span in mm [default: 600]",
      default_values=["600"],
    ),
    @argparse.OptionArg(
      "reference_px",
      long="reference-px",
      about="buffer pixels spanning reference-mm [default: 5100]",
      default_values=["5100"],
    ),
    @argparse.OptionArg(
      "distance_mm",
      long="distance-mm",
      about="viewing distance in mm [default: 600]",
      default_values=["600"],
    ),
  ]
}

///|
fn target_options() -> Array[@argparse.OptionArg] {
  [
    @argparse.OptionArg(
      "frequency",
      long="frequency-cpd",
      about="carrier spatial frequency in cycles/degree [default: 2]",
      default_values=["2"],
    ),
    @argparse.OptionArg(
      "direction",
      long="direction-deg",
      about="carrier direction counterclockwise from +x in degrees [default: 0]",
      default_values=["0"],
    ),
    @argparse.OptionArg(
      "phase",
      long="phase-deg",
      about="carrier cosine phase in degrees [default: 0]",
      default_values=["0"],
    ),
    @argparse.OptionArg(
      "contrast",
      long="contrast",
      about="nominal Michelson contrast in [0, 1] [default: 0.4]",
      default_values=["0.4"],
    ),
    @argparse.OptionArg(
      "sigma_u",
      long="sigma-u-deg",
      about="Gaussian envelope SD along the carrier in degrees [default: 0.25]",
      default_values=["0.25"],
    ),
    @argparse.OptionArg(
      "sigma_v",
      long="sigma-v-deg",
      about="Gaussian envelope SD perpendicular to the carrier in degrees [default: 0.5]",
      default_values=["0.5"],
    ),
    @argparse.OptionArg(
      "x",
      long="x-deg",
      about="target centre offset right of image centre in degrees [default: 0]",
      default_values=["0"],
    ),
    @argparse.OptionArg(
      "y",
      long="y-deg",
      about="target centre offset above image centre in degrees [default: 0]",
      default_values=["0"],
    ),
  ]
}

///|
fn envelope_position_options() -> Array[@argparse.OptionArg] {
  [
    @argparse.OptionArg(
      "sigma_u",
      long="sigma-u-deg",
      about="Gaussian envelope SD along the carrier in degrees [default: 0.25]",
      default_values=["0.25"],
    ),
    @argparse.OptionArg(
      "sigma_v",
      long="sigma-v-deg",
      about="Gaussian envelope SD perpendicular to the carrier in degrees [default: 0.5]",
      default_values=["0.5"],
    ),
    @argparse.OptionArg(
      "x",
      long="x-deg",
      about="target centre offset right of image centre in degrees [default: 0]",
      default_values=["0"],
    ),
    @argparse.OptionArg(
      "y",
      long="y-deg",
      about="target centre offset above image centre in degrees [default: 0]",
      default_values=["0"],
    ),
  ]
}

///|
fn build_command() -> @argparse.Command {
  let single_options = image_options()
  add_options(single_options, target_options())
  single_options.push(
    @argparse.OptionArg(
      "output",
      short='o',
      long="output",
      about="output stimulus path",
      required=true,
    ),
  )
  single_options.push(
    @argparse.OptionArg(
      "manifest",
      long="manifest",
      about="manifest path [default: <output>.manifest.json]",
    ),
  )
  let batch_options = image_options()
  add_options(batch_options, envelope_position_options())
  batch_options.push(
    @argparse.OptionArg(
      "frequencies",
      long="frequencies",
      about="comma-separated spatial frequencies in cpd",
      default_values=["2"],
    ),
  )
  batch_options.push(
    @argparse.OptionArg(
      "directions",
      long="directions",
      about="comma-separated directions in degrees",
      default_values=["0"],
    ),
  )
  batch_options.push(
    @argparse.OptionArg(
      "phases",
      long="phases",
      about="comma-separated carrier phases in degrees",
      default_values=["0"],
    ),
  )
  batch_options.push(
    @argparse.OptionArg(
      "contrasts",
      long="contrasts",
      about="comma-separated nominal contrasts in [0, 1]",
      default_values=["0.4"],
    ),
  )
  batch_options.push(
    @argparse.OptionArg(
      "output_dir",
      short='O',
      long="output-dir",
      about="directory for generated stimuli and manifest.json",
      required=true,
    ),
  )
  batch_options.push(
    @argparse.OptionArg(
      "manifest",
      long="manifest",
      about="manifest path [default: <output-dir>/manifest.json]",
    ),
  )
  let layout_options : Array[@argparse.OptionArg] = [
    @argparse.OptionArg(
      "config",
      short='c',
      long="config",
      about="JSON file describing size, display and targets",
      required=true,
    ),
    @argparse.OptionArg(
      "output",
      short='o',
      long="output",
      about="output stimulus path (overrides config output)",
    ),
    @argparse.OptionArg(
      "manifest",
      long="manifest",
      about="manifest path (overrides config manifest)",
    ),
  ]
  @argparse.Command(
    "gabor-stimulus-cli",
    version="0.1.0",
    about="Generate deterministic Gabor stimulus images with the public GaborSight Science API.",
    subcommand_required=true,
    arg_required_else_help=true,
    subcommands=[
      @argparse.Command(
        "single",
        about="Render one target (or a centred target at --x-deg/--y-deg).",
        options=single_options,
      ),
      @argparse.Command(
        "batch",
        about="Render a deterministic frequency x direction x phase x contrast sweep.",
        options=batch_options,
      ),
      @argparse.Command(
        "layout",
        about="Render one or more positioned targets from a JSON configuration file.",
        options=layout_options,
      ),
    ],
  )
}

///|
fn get_value(
  matches : @argparse.Matches,
  key : String,
) -> String raise @stim.CliError {
  match matches.values.get(key) {
    Some([value, ..]) => value
    _ => raise @stim.InvalidArgument("missing value for option '\{key}'")
  }
}

///|
fn optional_value(matches : @argparse.Matches, key : String) -> String? {
  match matches.values.get(key) {
    Some([value, ..]) => Some(value)
    _ => None
  }
}

///|
fn parse_double_arg(
  matches : @argparse.Matches,
  key : String,
  label : String,
) -> Double raise @stim.CliError {
  let raw = get_value(matches, key)
  @string.parse_double(raw[:]) catch {
    _ => raise @stim.InvalidArgument("\{label} expects a number, got '\{raw}'")
  }
}

///|
fn parse_int_arg(
  matches : @argparse.Matches,
  key : String,
  label : String,
) -> Int32 raise @stim.CliError {
  let raw = get_value(matches, key)
  @string.parse_int(raw[:]) catch {
    _ =>
      raise @stim.InvalidArgument("\{label} expects an integer, got '\{raw}'")
  }
}

///|
fn parse_double_list(
  raw : String,
  label : String,
) -> Array[Double] raise @stim.CliError {
  let result : Array[Double] = []
  for part in raw.split(",") {
    let trimmed = part.trim()
    if trimmed.is_empty() {
      raise @stim.InvalidArgument("\{label} contains an empty value")
    }
    let value = @string.parse_double(trimmed) catch {
      _ =>
        raise @stim.InvalidArgument(
          "\{label} expects comma-separated numbers, got '\{raw}'",
        )
    }
    result.push(value)
  }
  if result.length() == 0 {
    raise @stim.InvalidArgument("\{label} needs at least one value")
  }
  result
}

///|
fn spec_with_target(
  matches : @argparse.Matches,
  target : @stim.TargetSpec,
) -> @stim.RenderSpec raise @stim.CliError {
  let display : @stim.DisplaySpec = {
    reference_mm: parse_double_arg(matches, "reference_mm", "--reference-mm"),
    reference_px: parse_double_arg(matches, "reference_px", "--reference-px"),
    distance_mm: parse_double_arg(matches, "distance_mm", "--distance-mm"),
  }
  let spec : @stim.RenderSpec = {
    width_px: parse_int_arg(matches, "width", "--width-px"),
    height_px: parse_int_arg(matches, "height", "--height-px"),
    background: parse_double_arg(matches, "background", "--background"),
    mode: @stim.parse_quantize_mode(get_value(matches, "mode")),
    format: @stim.parse_image_format(get_value(matches, "format")),
    display,
    targets: [target],
  }
  @stim.validate_render_spec(spec)
  spec
}

///|
fn spec_from_matches(
  matches : @argparse.Matches,
) -> @stim.RenderSpec raise @stim.CliError {
  let target : @stim.TargetSpec = {
    frequency_cpd: parse_double_arg(matches, "frequency", "--frequency-cpd"),
    sigma_u_deg: parse_double_arg(matches, "sigma_u", "--sigma-u-deg"),
    sigma_v_deg: parse_double_arg(matches, "sigma_v", "--sigma-v-deg"),
    direction_deg: parse_double_arg(matches, "direction", "--direction-deg"),
    phase_deg: parse_double_arg(matches, "phase", "--phase-deg"),
    contrast: parse_double_arg(matches, "contrast", "--contrast"),
    x_deg: parse_double_arg(matches, "x", "--x-deg"),
    y_deg: parse_double_arg(matches, "y", "--y-deg"),
  }
  spec_with_target(matches, target)
}

///|
fn batch_spec_from_matches(
  matches : @argparse.Matches,
) -> @stim.RenderSpec raise @stim.CliError {
  let target : @stim.TargetSpec = {
    ..@stim.TargetSpec::default(),
    sigma_u_deg: parse_double_arg(matches, "sigma_u", "--sigma-u-deg"),
    sigma_v_deg: parse_double_arg(matches, "sigma_v", "--sigma-v-deg"),
    x_deg: parse_double_arg(matches, "x", "--x-deg"),
    y_deg: parse_double_arg(matches, "y", "--y-deg"),
  }
  spec_with_target(matches, target)
}

///|
fn parent_dir(path : String) -> String? {
  match path.rev_split_once("/") {
    Some((dir, _)) => if dir.is_empty() { None } else { Some(dir.to_owned()) }
    None =>
      match path.rev_split_once("\\") {
        Some((dir, _)) =>
          if dir.is_empty() {
            None
          } else {
            Some(dir.to_owned())
          }
        None => None
      }
  }
}

///|
async fn ensure_parent(path : String) -> Unit raise @stim.CliError {
  match parent_dir(path) {
    Some(dir) =>
      @fs.mkdir(dir, recursive=true, allow_existing=true) catch {
        _ => raise @stim.InvalidArgument("cannot create directory '\{dir}'")
      }
    None => ()
  }
}

///|
async fn write_bytes(path : String, bytes : Bytes) -> Unit raise @stim.CliError {
  ensure_parent(path)
  @fs.write_binary(path, bytes) catch {
    _ => raise @stim.InvalidArgument("cannot write stimulus file '\{path}'")
  }
}

///|
async fn write_text(path : String, text : String) -> Unit raise @stim.CliError {
  ensure_parent(path)
  @fs.write_text(path, text) catch {
    _ => raise @stim.InvalidArgument("cannot write manifest file '\{path}'")
  }
}

///|
fn join_path(dir : String, name : String) -> String {
  if dir.has_suffix("/") || dir.has_suffix("\\") {
    dir + name
  } else {
    dir + "/" + name
  }
}

///|
async fn run_single(matches : @argparse.Matches) -> Unit raise @stim.CliError {
  let spec = spec_from_matches(matches)
  let output = get_value(matches, "output")
  let rendered = @stim.render_stimulus(spec)
  write_bytes(output, rendered.bytes)
  let manifest_path = match optional_value(matches, "manifest") {
    Some(path) => path
    None => output + ".manifest.json"
  }
  let records : Array[@stim.OutputRecord] = [
    { file_name: output, spec, rendered, },
  ]
  let manifest = @stim.manifest_json(ReadOnlyArray::from_iter(records.iter()))
  write_text(manifest_path, manifest)
  println(
    "wrote \{output} (\{spec.width_px}x\{spec.height_px}, \{spec.format.name()}, \{rendered.bytes.length()} bytes)",
  )
  println("manifest \{manifest_path}")
}

///|
async fn run_batch(matches : @argparse.Matches) -> Unit raise @stim.CliError {
  let image_spec = batch_spec_from_matches(matches)
  let template = image_spec.targets[0]
  let frequencies = parse_double_list(
    get_value(matches, "frequencies"),
    "--frequencies",
  )
  let directions = parse_double_list(
    get_value(matches, "directions"),
    "--directions",
  )
  let phases = parse_double_list(get_value(matches, "phases"), "--phases")
  let contrasts = parse_double_list(
    get_value(matches, "contrasts"),
    "--contrasts",
  )
  let base : @stim.RenderSpec = { ..image_spec, targets: [template], }
  let items = @stim.expand_batch(
    base, frequencies, directions, phases, contrasts,
  )
  let output_dir = get_value(matches, "output_dir")
  @fs.mkdir(output_dir, recursive=true, allow_existing=true) catch {
    _ =>
      raise @stim.InvalidArgument(
        "cannot create output directory '\{output_dir}'",
      )
  }
  let records : Array[@stim.OutputRecord] = []
  let mut written_bytes = 0
  for item in items {
    let rendered = @stim.render_stimulus(item.spec)
    let path = join_path(output_dir, item.file_name)
    write_bytes(path, rendered.bytes)
    written_bytes += rendered.bytes.length()
    records.push({ file_name: path, spec: item.spec, rendered, })
  }
  let manifest_path = match optional_value(matches, "manifest") {
    Some(path) => path
    None => join_path(output_dir, "manifest.json")
  }
  let manifest = @stim.manifest_json(ReadOnlyArray::from_iter(records.iter()))
  write_text(manifest_path, manifest)
  println(
    "wrote \{records.length()} stimuli to \{output_dir} (\{written_bytes} bytes)",
  )
  println("manifest \{manifest_path}")
}

///|
async fn run_layout(matches : @argparse.Matches) -> Unit raise @stim.CliError {
  let config_path = get_value(matches, "config")
  let text = @fs.read_text(config_path) catch {
    _ =>
      raise @stim.InvalidArgument(
        "cannot read configuration file '\{config_path}'",
      )
  }
  let config = @stim.parse_layout_config(text)
  let output = match optional_value(matches, "output") {
    Some(path) => Some(path)
    None => config.output
  }
  let output = match output {
    Some(path) => path
    None =>
      raise @stim.InvalidArgument(
        "layout needs an output path via --output or config.output",
      )
  }
  let manifest_path = match optional_value(matches, "manifest") {
    Some(path) => Some(path)
    None => config.manifest
  }
  let manifest_path = match manifest_path {
    Some(path) => path
    None => output + ".manifest.json"
  }
  let rendered = @stim.render_stimulus(config.spec)
  write_bytes(output, rendered.bytes)
  let records : Array[@stim.OutputRecord] = [
    { file_name: output, spec: config.spec, rendered, },
  ]
  let manifest = @stim.manifest_json(ReadOnlyArray::from_iter(records.iter()))
  write_text(manifest_path, manifest)
  println(
    "wrote \{output} (\{config.spec.width_px}x\{config.spec.height_px}, \{config.spec.targets.length()} target(s), \{rendered.bytes.length()} bytes)",
  )
  println("manifest \{manifest_path}")
}

///|
async fn run(matches : @argparse.Matches) -> Unit raise @stim.CliError {
  match matches.subcommand {
    Some(("single", sub)) => run_single(sub)
    Some(("batch", sub)) => run_batch(sub)
    Some(("layout", sub)) => run_layout(sub)
    _ =>
      raise @stim.InvalidArgument(
        "missing subcommand: use single, batch, or layout",
      )
  }
}

///|
async fn report_error(message : String) -> Unit {
  @stdio.stderr.write(@utf8.encode("error: \{message}\n")) catch {
    _ => ()
  }
}

///|
async fn main {
  let outcome = build_command().parse_outcome(argv=@env.args()[1:])
  match outcome {
    @argparse.Help(text) => {
      println(text)
      @env.exit(0)
    }
    @argparse.Version(text) => {
      println(text)
      @env.exit(0)
    }
    @argparse.Failed(err) => {
      @stdio.stderr.write(@utf8.encode("\{err}\n")) catch {
        _ => ()
      }
      @env.exit(2)
    }
    @argparse.Parsed(matches) => {
      let result : Result[Unit, String] = Ok(run(matches)) catch {
        @stim.InvalidArgument(message) => Err(message)
      }
      let code = match result {
        Ok(_) => 0
        Err(message) => {
          report_error(message)
          2
        }
      }
      @env.exit(code)
    }
  }
}
