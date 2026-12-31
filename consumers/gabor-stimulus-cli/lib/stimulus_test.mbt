///|
fn reject_message(action : () -> Unit raise @stim.CliError) -> String {
  let outcome : Result[Unit, String] = Ok(action()) catch {
    @stim.InvalidArgument(message) => Err(message)
  }
  match outcome {
    Ok(_) => ""
    Err(message) => message
  }
}

///|
test "centred 5x5 frame matches the documented centre sample" {
  let spec : @stim.RenderSpec = {
    width_px: 5,
    height_px: 5,
    background: 0.5,
    mode: @stim.Nearest,
    format: @stim.Pgm,
    display: @stim.DisplaySpec::default(),
    targets: [@stim.TargetSpec::default()],
  }
  let rendered = @stim.render_stimulus(spec)
  assert_eq(rendered.width_px, 5)
  assert_eq(rendered.height_px, 5)
  assert_eq(rendered.placements.length(), 1)
  assert_eq(rendered.placements[0].window_left_px, 0)
  assert_eq(rendered.placements[0].window_top_px, 0)
  assert_eq(rendered.placements[0].window_width_px, 5)
  assert_eq(rendered.placements[0].window_height_px, 5)
  assert_eq(rendered.placements[0].center_x_deg, 0.0)
  assert_eq(rendered.placements[0].center_y_deg, 0.0)
  assert_eq(rendered.bytes.length(), 11 + 25)
  assert_eq(rendered.bytes[0].to_int(), 80)
  assert_eq(rendered.bytes[1].to_int(), 53)
  assert_eq(rendered.bytes[2].to_int(), 10)
  assert_eq(rendered.bytes[10].to_int(), 10)
  assert_eq(rendered.bytes[11 + 12].to_int(), 218)
}

///|
test "raw gray8 and pgm carry identical pixels" {
  let base : @stim.RenderSpec = {
    width_px: 5,
    height_px: 5,
    background: 0.5,
    mode: @stim.Nearest,
    format: @stim.Pgm,
    display: @stim.DisplaySpec::default(),
    targets: [@stim.TargetSpec::default()],
  }
  let pgm = @stim.render_stimulus(base)
  let raw = @stim.render_stimulus({ ..base, format: @stim.Gray8, })
  let header_length = @stim.pgm_header(5, 5).length()
  assert_eq(pgm.bytes.length(), header_length + raw.bytes.length())
  assert_eq(raw.bytes.length(), 25)
  for index in 0..<raw.bytes.length() {
    assert_eq(pgm.bytes[header_length + index], raw.bytes[index])
  }
}

///|
test "batch expands in deterministic order with stable file names" {
  let base : @stim.RenderSpec = {
    width_px: 5,
    height_px: 5,
    background: 0.5,
    mode: @stim.Nearest,
    format: @stim.Pgm,
    display: @stim.DisplaySpec::default(),
    targets: [@stim.TargetSpec::default()],
  }
  let items = @stim.expand_batch(base, [2.0, 4.0], [0.0, 90.0], [0.0], [
    0.2, 0.4,
  ])
  assert_eq(items.length(), 8)
  assert_eq(items[0].file_name, "gabor-000.pgm")
  assert_eq(items[7].file_name, "gabor-007.pgm")
  assert_eq(items[0].spec.targets[0].frequency_cpd, 2.0)
  assert_eq(items[0].spec.targets[0].contrast, 0.2)
  assert_eq(items[1].spec.targets[0].contrast, 0.4)
  assert_eq(items[2].spec.targets[0].direction_deg, 90.0)
  assert_eq(items[4].spec.targets[0].frequency_cpd, 4.0)
  let raw_items = @stim.expand_batch(
    { ..base, format: @stim.Gray8, },
    [2.0],
    [0.0],
    [0.0],
    [0.4],
  )
  assert_eq(raw_items[0].file_name, "gabor-000.gray8")
}

///|
test "manifest is valid JSON with replayable parameters" {
  let spec : @stim.RenderSpec = {
    width_px: 5,
    height_px: 5,
    background: 0.5,
    mode: @stim.Nearest,
    format: @stim.Pgm,
    display: @stim.DisplaySpec::default(),
    targets: [@stim.TargetSpec::default()],
  }
  let rendered = @stim.render_stimulus(spec)
  let records : Array[@stim.OutputRecord] = [
    { file_name: "sample.pgm", spec, rendered, },
  ]
  let manifest = @stim.manifest_json(ReadOnlyArray::from_iter(records.iter()))
  let parsed = @json.parse(manifest)
  guard parsed is { "schema": String(schema), "entries": [first, ..], .. } else {
    fail("unexpected manifest shape")
  }
  assert_eq(schema, "gabor-stimulus-manifest-v1")
  guard first
    is {
      "file": String(file),
      "targets": [
        {
          "frequency_cpd": Number(frequency, ..),
          "requested_x_deg": Number(x, ..),
          "window_px": { "width_px": Number(width, ..), .. },
          ..
        },
      ],
      ..
    } else {
    fail("unexpected entry shape")
  }
  assert_eq(file, "sample.pgm")
  assert_eq(frequency.to_int(), 2)
  assert_eq(x.to_int(), 0)
  assert_eq(width.to_int(), 5)
  assert_true(manifest.contains("\"science_version_tested\": \"0.6.1\""))
}

///|
test "invalid parameters produce field-specific errors" {
  let base : @stim.RenderSpec = {
    width_px: 5,
    height_px: 5,
    background: 0.5,
    mode: @stim.Nearest,
    format: @stim.Pgm,
    display: @stim.DisplaySpec::default(),
    targets: [@stim.TargetSpec::default()],
  }
  let bad_frequency = reject_message(() => {
    let target = { ..base.targets[0], frequency_cpd: 0.0, }
    @stim.validate_render_spec({ ..base, targets: [target], })
  })
  assert_true(bad_frequency.contains("frequency_cpd"))
  let bad_contrast = reject_message(() => {
    let target = { ..base.targets[0], contrast: 1.5, }
    @stim.validate_render_spec({ ..base, targets: [target], })
  })
  assert_true(bad_contrast.contains("contrast"))
  let bad_background = reject_message(() => {
    @stim.validate_render_spec({ ..base, background: -0.1, })
  })
  assert_true(bad_background.contains("background"))
  let bad_area = reject_message(() => {
    @stim.validate_render_spec({ ..base, width_px: 4096, height_px: 1025, })
  })
  assert_true(bad_area.contains("limit"))
  let bad_position = reject_message(() => {
    let target = { ..base.targets[0], x_deg: 40.0, }
    ignore(
      @stim.render_stimulus({
        ..base,
        width_px: 64,
        height_px: 64,
        targets: [target],
      }),
    )
  })
  assert_true(bad_position.contains("canvas"))
  let bad_args = reject_message(() => {
    ignore(@stim.parse_quantize_mode("gaussian"))
  })
  assert_true(bad_args.contains("nearest"))
}

///|
test "off-centre targets keep their windows inside the canvas" {
  let spec : @stim.RenderSpec = {
    width_px: 128,
    height_px: 128,
    background: 0.5,
    mode: @stim.Nearest,
    format: @stim.Pgm,
    display: @stim.DisplaySpec::default(),
    targets: [
      { ..@stim.TargetSpec::default(), x_deg: 0.5, y_deg: 0.0, },
      { ..@stim.TargetSpec::default(), x_deg: 0.0, y_deg: -0.5, },
    ],
  }
  let rendered = @stim.render_stimulus(spec)
  assert_eq(rendered.placements.length(), 2)
  for placement in rendered.placements {
    assert_true(placement.window_left_px >= 0)
    assert_true(placement.window_top_px >= 0)
    assert_true(placement.window_left_px + placement.window_width_px <= 128)
    assert_true(placement.window_top_px + placement.window_height_px <= 128)
  }
  assert_true(rendered.placements[0].center_x_deg > 0.4)
  assert_true(rendered.placements[1].center_y_deg < -0.4)
}

///|
test "layout JSON parses multi-target configurations and rejects bad input" {
  let text =
    #|{
    #|  "width_px": 256,
    #|  "height_px": 256,
    #|  "background": 0.5,
    #|  "mode": "nearest",
    #|  "format": "pgm",
    #|  "output": "two.pgm",
    #|  "targets": [
    #|    {"frequency_cpd": 2, "direction_deg": 0, "x_deg": -0.5, "y_deg": 0.5},
    #|    {"frequency_cpd": 4, "direction_deg": 45, "phase_deg": 90, "contrast": 0.2, "x_deg": 0.5, "y_deg": -0.5}
    #|  ]
    #|}
  let config = @stim.parse_layout_config(text)
  assert_eq(config.spec.width_px, 256)
  assert_eq(config.spec.targets.length(), 2)
  assert_eq(config.spec.targets[1].frequency_cpd, 4.0)
  assert_true(config.output is Some("two.pgm"))
  let rendered = @stim.render_stimulus(config.spec)
  assert_eq(rendered.placements.length(), 2)
  let bad_json = reject_message(() => {
    ignore(@stim.parse_layout_config("{\"targets\": []}"))
  })
  assert_true(bad_json.contains("at least one target"))
  let bad_type = reject_message(() => {
    ignore(
      @stim.parse_layout_config(
        "{\"targets\": [{\"frequency_cpd\": \"fast\"}]}",
      ),
    )
  })
  assert_true(bad_type.contains("frequency_cpd"))
}
