///|
fn checked_area(width : Int32, height : Int32) -> Int32 raise FrameError {
  guard width > 0 && height > 0 else { raise InvalidSize }
  guard width <= 2147483647 / height else { raise AreaOverflow }
  let count = width * height
  guard count <= 4194304 else { raise PixelLimit }
  count
}

///|
fn signed_gap(
  display : @geometry.Display,
  pixel_px : Double,
  center_px : Double,
) -> Double raise @geometry.GeometryError {
  let gap = display.separation_deg(a_px=pixel_px, b_px=center_px)
  if pixel_px < center_px {
    -gap
  } else {
    gap
  }
}

///|
priv struct PreparedWindow {
  half_width : Double
  half_height : Double
  center_x : Double
  center_y : Double
  carrier : @gabor.Gabor
}

///|
fn prepare_window(
  display : @geometry.Display,
  width_px : Int32,
  height_px : Int32,
  window : Window,
  target : Target,
  background : @photometry.LinearLight,
) -> PreparedWindow raise FrameError {
  let half_width = width_px.to_double() / 2
  let half_height = height_px.to_double() / 2
  let left = window.left_px.to_double() - half_width
  let top = half_height - window.top_px.to_double()
  let span_x = window.width_px.to_double()
  let span_y = window.height_px.to_double()
  let center_x = left + span_x / 2
  let center_y = top - span_y / 2
  @geometry.check_bounds(
    image_width_px=width_px,
    image_height_px=height_px,
    center_x_px=center_x,
    center_y_px=center_y,
    width_px=span_x,
    height_px=span_y,
  ) catch {
    err => raise Geometry(err)
  }
  let frequency_cpd = target.frequency_cpd
  let carrier = @gabor.Gabor::new(
    frequency_cpd~,
    sigma_u_deg=target.sigma_u_deg,
    sigma_v_deg=target.sigma_v_deg,
    direction_deg=target.direction_deg,
    phase_deg=target.phase_deg,
    background~,
    contrast=target.contrast,
  ) catch {
    err => raise Carrier(err)
  }
  let direction = target.direction_deg.mod(180).abs()
  if direction != 90 {
    ignore(
      display.check_sampling(min_px=left, max_px=left + span_x, frequency_cpd~) catch {
        err => raise SamplingX(err)
      },
    )
  }
  if direction != 0 {
    ignore(
      display.check_sampling(min_px=top - span_y, max_px=top, frequency_cpd~) catch {
        err => raise SamplingY(err)
      },
    )
  }
  { half_width, half_height, center_x, center_y, carrier, }
}

///|
fn angular_offsets(
  display : @geometry.Display,
  prepared : PreparedWindow,
  row : Int32,
  column : Int32,
) -> (Double, Double) raise FrameError {
  let x_deg = signed_gap(
    display,
    column.to_double() + 0.5 - prepared.half_width,
    prepared.center_x,
  ) catch {
    err => raise Geometry(err)
  }
  let y_deg = signed_gap(
    display,
    prepared.half_height - row.to_double() - 0.5,
    prepared.center_y,
  ) catch {
    err => raise Geometry(err)
  }
  (x_deg, y_deg)
}

///|
fn sample_at(
  display : @geometry.Display,
  prepared : PreparedWindow,
  row : Int32,
  column : Int32,
) -> @photometry.LinearLight raise FrameError {
  let (x_deg, y_deg) = angular_offsets(display, prepared, row, column)
  prepared.carrier.sample(x_deg~, y_deg~) catch {
    err => raise Carrier(err)
  }
}

///|
fn encode_sample(light : @photometry.LinearLight) -> Sample raise FrameError {
  let encoded = light.encode() catch { err => raise Encoding(err) }
  { linear: light, srgb: encoded, }
}

///|
fn encode_byte(
  srgb : @photometry.Srgb,
  mode : Mode,
  row : Int32,
  column : Int32,
) -> Byte raise FrameError {
  let mode : @quantization.Mode = match mode {
    Nearest => Nearest
    Bayer4 => Bayer4(x=column, y=row)
  }
  @quantization.gray8(srgb, mode~) catch {
    err => raise Quantization(err)
  }
}

///|
// Same signed_gap call and canvas coordinate as angular_offsets, evaluated
// once per distinct column/row and reused. Values are bit-identical.
fn precompute_x_angles(
  display : @geometry.Display,
  prepared : PreparedWindow,
  start_column : Int32,
  count : Int32,
) -> ReadOnlyArray[Double] raise FrameError {
  ReadOnlyArray::makei(count, index => {
    let column = start_column + index
    signed_gap(
      display,
      column.to_double() + 0.5 - prepared.half_width,
      prepared.center_x,
    ) catch {
      err => raise Geometry(err)
    }
  })
}

///|
fn precompute_y_angles(
  display : @geometry.Display,
  prepared : PreparedWindow,
  start_row : Int32,
  count : Int32,
) -> ReadOnlyArray[Double] raise FrameError {
  ReadOnlyArray::makei(count, index => {
    let row = start_row + index
    signed_gap(
      display,
      prepared.half_height - row.to_double() - 0.5,
      prepared.center_y,
    ) catch {
      err => raise Geometry(err)
    }
  })
}

///|
// Only precompute when the area is large relative to the two axes, keeping
// the extra axis buffers bounded. If either axis raises, return None so the
// original per-pixel path reproduces the exact failure order and cause.
fn precompute_axes(
  display : @geometry.Display,
  prepared : PreparedWindow,
  start_column : Int32,
  start_row : Int32,
  width : Int32,
  height : Int32,
) -> (ReadOnlyArray[Double], ReadOnlyArray[Double])? {
  let area = width.to_int64() * height.to_int64()
  let axis_count = (width + height).to_int64()
  if area <= axis_count * 4L {
    return None
  }
  let xs : ReadOnlyArray[Double]? = Some(
    precompute_x_angles(display, prepared, start_column, width),
  ) catch {
    _ => None
  }
  let ys : ReadOnlyArray[Double]? = Some(
    precompute_y_angles(display, prepared, start_row, height),
  ) catch {
    _ => None
  }
  match (xs, ys) {
    (Some(xs), Some(ys)) => Some((xs, ys))
    _ => None
  }
}

///|
/// Render a single pixel-aligned window. Reject invalid size, bounds, carrier,
/// local sampling or light before exposing any output. No external state.
pub fn generate_stimulus(
  display~ : @geometry.Display,
  width_px~ : Int32,
  height_px~ : Int32,
  window~ : Window,
  target~ : Target,
  background~ : @photometry.LinearLight,
  mode~ : Mode,
) -> Frame raise FrameError {
  let count = checked_area(width_px, height_px)
  let prepared = prepare_window(
    display, width_px, height_px, window, target, background,
  )
  let axes = precompute_axes(
    display,
    prepared,
    window.left_px,
    window.top_px,
    window.width_px,
    window.height_px,
  )
  let background_srgb = background.encode() catch { err => raise Encoding(err) }
  let background_sample : Sample = {
    linear: background,
    srgb: background_srgb,
  }
  let samples : ReadOnlyArray[Sample] = match axes {
    Some((xs, ys)) =>
      ReadOnlyArray::makei(count, index => {
        let (row, column) = pixel_at(index, width_px)
        if column >= window.left_px &&
          column < window.left_px + window.width_px &&
          row >= window.top_px &&
          row < window.top_px + window.height_px {
          let x_deg = xs[column - window.left_px]
          let y_deg = ys[row - window.top_px]
          let light = prepared.carrier.sample(x_deg~, y_deg~) catch {
            err => raise Carrier(err)
          }
          encode_sample(light)
        } else {
          background_sample
        }
      })
    None =>
      ReadOnlyArray::makei(count, index => {
        let (row, column) = pixel_at(index, width_px)
        let light = if column >= window.left_px &&
          column < window.left_px + window.width_px &&
          row >= window.top_px &&
          row < window.top_px + window.height_px {
          sample_at(display, prepared, row, column)
        } else {
          background
        }
        if light.value == background.value {
          background_sample
        } else {
          encode_sample(light)
        }
      })
  }
  let gray8 = Bytes::makei(count, index => {
    let (row, column) = pixel_at(index, width_px)
    encode_byte(samples[index].srgb, mode, row, column)
  })
  { width_px, height_px, samples, gray8, }
}
