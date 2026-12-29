///|
priv struct PreparedPlacement {
  window : Window
  prepared : PreparedWindow
  contrast : Double
  x_angles : ReadOnlyArray[Double]?
  y_angles : ReadOnlyArray[Double]?
}

///|
fn prepare_placements(
  display : @geometry.Display,
  width_px : Int32,
  height_px : Int32,
  targets : ReadOnlyArray[PlacedTarget],
  background : @photometry.LinearLight,
) -> ReadOnlyArray[PreparedPlacement] raise LayoutError {
  ReadOnlyArray::makei(targets.length(), index => {
    let placement = targets[index]
    let window = placement.window
    let prepared = try {
      let prepared = prepare_window(
        display,
        width_px,
        height_px,
        window,
        placement.target,
        background,
      )
      let (center_x, center_y) = (
        display.offset_px(position_deg=placement.x_deg),
        display.offset_px(position_deg=placement.y_deg),
      ) catch {
        err => raise Geometry(err)
      }
      let left = window.left_px.to_double() - prepared.half_width
      let top = prepared.half_height - window.top_px.to_double()
      guard center_x > left &&
        center_x < left + window.width_px.to_double() &&
        center_y < top &&
        center_y > top - window.height_px.to_double() else {
        raise Geometry(@geometry.OutsideImage)
      }
      { ..prepared, center_x, center_y, }
    } catch {
      cause => raise Placement(index~, cause~)
    }
    let axes = precompute_axes(
      display,
      prepared,
      window.left_px,
      window.top_px,
      window.width_px,
      window.height_px,
    )
    let (x_angles, y_angles) = match axes {
      Some((xs, ys)) => (Some(xs), Some(ys))
      None => (None, None)
    }
    {
      window,
      prepared,
      contrast: placement.target.contrast,
      x_angles,
      y_angles,
    }
  })
}

///|
fn PreparedPlacement::covers(
  self : PreparedPlacement,
  row : Int32,
  column : Int32,
) -> Bool {
  let window = self.window
  self.contrast != 0 &&
  row >= window.top_px &&
  row < window.top_px + window.height_px &&
  column >= window.left_px &&
  column < window.left_px + window.width_px
}

///|
fn carrier_at(
  display : @geometry.Display,
  placement : PreparedPlacement,
  row : Int32,
  column : Int32,
  index : Int32,
) -> Double raise LayoutError {
  let prepared = placement.prepared
  let (x_deg, y_deg) = match (placement.x_angles, placement.y_angles) {
    (Some(xs), Some(ys)) => {
      let window = placement.window
      (xs[column - window.left_px], ys[row - window.top_px])
    }
    _ =>
      angular_offsets(display, prepared, row, column) catch {
        cause => raise Placement(index~, cause~)
      }
  }
  prepared.carrier.carrier_sample(x_deg~, y_deg~) catch {
    err => raise Placement(index~, cause=Carrier(err))
  }
}

///|
fn composite_at(
  display : @geometry.Display,
  targets : ReadOnlyArray[PreparedPlacement],
  background : @photometry.LinearLight,
  row : Int32,
  column : Int32,
) -> @photometry.LinearLight raise LayoutError {
  let mut count = 0
  let mut index = 0
  let mut single = 0.0
  let mut sum = 0.0
  for i, placement in targets {
    if placement.covers(row, column) {
      single = carrier_at(display, placement, row, column, i)
      index = i
      sum += placement.contrast * single
      count += 1
    }
  }
  if count == 0 {
    return background
  }
  if count == 1 {
    return background.modulate(contrast=targets[index].contrast, sample=single) catch {
      cause => raise Placement(index~, cause=Carrier(Photometry(cause)))
    }
  }
  if background.value == 0 {
    return background
  }
  let light = background.value * (1.0 + sum)
  // Each term has magnitude <= 1. This conservative absolute bound covers
  // rounding of n products, n accumulated additions and the final light.
  let n = count.to_double()
  let margin = 0x1.0p-50 * n * n
  if light > margin && light < 1.0 - margin {
    return @photometry.LinearLight::new(light) catch {
      cause => raise CompositeLight(row~, column~, cause~)
    }
  }
  if light < -margin || light > 1.0 + margin {
    raise CompositeLight(row~, column~, cause=@photometry.OutOfRange)
  }
  let mut factor = 1N << 2148
  for i, placement in targets {
    if placement.covers(row, column) {
      let carrier = carrier_at(display, placement, row, column, i)
      factor += binary_units(placement.contrast) * binary_units(carrier)
    }
  }
  exact_light(background, factor) catch {
    cause => raise CompositeLight(row~, column~, cause~)
  }
}

///|
fn render_layout_pixels(
  display : @geometry.Display,
  output : Window,
  count : Int32,
  targets : ReadOnlyArray[PreparedPlacement],
  background : @photometry.LinearLight,
  mode : Mode,
) -> Frame raise LayoutError {
  let width_px = output.width_px
  let height_px = output.height_px
  let background_srgb = background.encode() catch {
    err => raise Output(Render(Encoding(err)))
  }
  let background_sample : Sample = {
    linear: background,
    srgb: background_srgb,
  }
  let samples : ReadOnlyArray[Sample] = ReadOnlyArray::makei(count, index => {
    let (row, column) = pixel_at(index, width_px)
    let light = composite_at(
      display,
      targets,
      background,
      output.top_px + row,
      output.left_px + column,
    )
    if light.value == background.value {
      background_sample
    } else {
      encode_sample(light) catch {
        cause => raise Output(Render(cause))
      }
    }
  })
  let gray8 = Bytes::makei(count, index => {
    let (row, column) = pixel_at(index, width_px)
    encode_byte(
      samples[index].srgb,
      mode,
      output.top_px + row,
      output.left_px + column,
    ) catch {
      cause => raise Output(Render(cause))
    }
  })
  { width_px, height_px, samples, gray8, }
}

///|
pub fn generate_layout(
  display~ : @geometry.Display,
  width_px~ : Int32,
  height_px~ : Int32,
  targets~ : ReadOnlyArray[PlacedTarget],
  background~ : @photometry.LinearLight,
  mode~ : Mode,
) -> Frame raise LayoutError {
  let count = checked_area(width_px, height_px) catch {
    cause => raise Output(Render(cause))
  }
  let placements = prepare_placements(
    display, width_px, height_px, targets, background,
  )
  render_layout_pixels(
    display,
    { left_px: 0, top_px: 0, width_px, height_px, },
    count,
    placements,
    background,
    mode,
  )
}

///|
pub fn generate_local_layout(
  display~ : @geometry.Display,
  canvas_width_px~ : Int32,
  canvas_height_px~ : Int32,
  window~ : Window,
  targets~ : ReadOnlyArray[PlacedTarget],
  background~ : @photometry.LinearLight,
  mode~ : Mode,
) -> LocalFrame raise LayoutError {
  let count = checked_output_window(canvas_width_px, canvas_height_px, window) catch {
    cause => raise Output(cause)
  }
  let placements = prepare_placements(
    display, canvas_width_px, canvas_height_px, targets, background,
  )
  let pixels = render_layout_pixels(
    display, window, count, placements, background, mode,
  )
  let background_srgb = background.encode() catch {
    cause => raise Output(Render(Encoding(cause)))
  }
  { canvas_width_px, canvas_height_px, window, pixels, background_srgb, }
}
