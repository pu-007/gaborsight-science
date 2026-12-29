///|
fn is_space(value : Int32) -> Bool {
  value == 32 || value == 10 || value == 13 || value == 9
}

///|
async fn read_pgm(path : String) -> (Int32, Int32, Bytes) {
  let data = @fs.read_binary(path)
  guard data.length() >= 2 && data[0].to_int() == 80 && data[1].to_int() == 53 else {
    fail("\{path}: expected a P5 PGM file")
  }
  let mut index = 2
  let tokens : Array[Int32] = []
  while tokens.length() < 3 {
    while index < data.length() && is_space(data[index].to_int()) {
      index += 1
    }
    guard index < data.length() else { fail("\{path}: truncated PGM header") }
    if data[index].to_int() == 35 {
      while index < data.length() && data[index].to_int() != 10 {
        index += 1
      }
      continue
    }
    let mut value = 0
    while index < data.length() && !is_space(data[index].to_int()) {
      let digit = data[index].to_int() - 48
      guard digit >= 0 && digit <= 9 else {
        fail("\{path}: invalid PGM header digit")
      }
      value = value * 10 + digit
      index += 1
    }
    tokens.push(value)
  }
  guard tokens[2] == 255 else {
    fail("\{path}: only maxval 255 grayscale PGM is supported")
  }
  guard index < data.length() else { fail("\{path}: missing pixel data") }
  index += 1
  let width = tokens[0]
  let height = tokens[1]
  let count = width * height
  guard data.length() - index == count else {
    fail("\{path}: expected \{count} pixel bytes, got \{data.length() - index}")
  }
  (width, height, data.clamped_view(start=index, end=index + count).to_owned())
}

///|
fn push_u32_be(out : Array[Byte], value : UInt32) -> Unit {
  out.push(((value >> 24) & 0xFFU).to_byte())
  out.push(((value >> 16) & 0xFFU).to_byte())
  out.push(((value >> 8) & 0xFFU).to_byte())
  out.push((value & 0xFFU).to_byte())
}

///|
fn push_u16_le(out : Array[Byte], value : Int32) -> Unit {
  out.push((value & 0xFF).to_byte())
  out.push(((value >> 8) & 0xFF).to_byte())
}

///|
fn push_ascii(out : Array[Byte], text : String) -> Unit {
  for char in text.iter() {
    out.push(char.to_int().to_byte())
  }
}

///|
fn crc32(bytes : Array[Byte], start : Int32, end : Int32) -> UInt32 {
  let mut crc = 0xFFFFFFFFU
  for index in start..<end {
    crc = crc ^ bytes[index].to_uint()
    for _ in 0..<8 {
      let mask = if (crc & 1U) != 0U { 0xEDB88320U } else { 0U }
      crc = (crc >> 1) ^ mask
    }
  }
  crc ^ 0xFFFFFFFFU
}

///|
fn adler32(bytes : Array[Byte]) -> UInt32 {
  let mut a = 1U
  let mut b = 0U
  for byte in bytes {
    a = (a + byte.to_uint()) % 65521U
    b = (b + a) % 65521U
  }
  (b << 16) | a
}

///|
fn push_chunk(out : Array[Byte], kind : String, payload : Array[Byte]) -> Unit {
  push_u32_be(out, payload.length().reinterpret_as_uint())
  let kind_start = out.length()
  push_ascii(out, kind)
  for byte in payload {
    out.push(byte)
  }
  let checksum = crc32(out, kind_start, out.length())
  push_u32_be(out, checksum)
}

///|
async fn write_png(
  path : String,
  width : Int32,
  height : Int32,
  pixels : Array[Byte],
) -> Unit {
  let raw : Array[Byte] = []
  for row in 0..<height {
    raw.push(b'\x00')
    for column in 0..<width {
      raw.push(pixels[row * width + column])
    }
  }
  let out : Array[Byte] = []
  for byte in [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A] {
    out.push(byte.to_byte())
  }
  let header : Array[Byte] = []
  push_u32_be(header, width.reinterpret_as_uint())
  push_u32_be(header, height.reinterpret_as_uint())
  header.push(b'\x08')
  header.push(b'\x00')
  header.push(b'\x00')
  header.push(b'\x00')
  header.push(b'\x00')
  push_chunk(out, "IHDR", header)
  let zlib : Array[Byte] = []
  zlib.push(b'\x78')
  zlib.push(b'\x01')
  let total = raw.length()
  let block_count = (total + 65534) / 65535
  let mut position = 0
  for block in 0..<block_count {
    let length = (total - position).min(65535)
    let is_final = block + 1 == block_count
    zlib.push(if is_final { b'\x01' } else { b'\x00' })
    push_u16_le(zlib, length)
    push_u16_le(zlib, 65535 - length)
    for offset in 0..<length {
      zlib.push(raw[position + offset])
    }
    position += length
  }
  push_u32_be(zlib, adler32(raw))
  push_chunk(out, "IDAT", zlib)
  push_chunk(out, "IEND", [])
  @fs.write_binary(path, Bytes::from_iter(out.iter()))
}

///|
async fn main {
  let args = @env.args()[1:]
  guard args.length() >= 3 else {
    fail(
      "usage: moon run tools/sheet -- output.png input1.pgm [input2.pgm ...]",
    )
  }
  let output = args[0]
  let inputs = args[1:]
  let panels : Array[(Int32, Int32, Bytes)] = []
  for input in inputs {
    panels.push(read_pgm(input))
  }
  let columns = 2
  let rows = (panels.length() + columns - 1) / columns
  let gap = 12
  let mut panel_width = 0
  let mut panel_height = 0
  for panel in panels {
    if panel.0 > panel_width {
      panel_width = panel.0
    }
    if panel.1 > panel_height {
      panel_height = panel.1
    }
  }
  let sheet_width = columns * panel_width + (columns + 1) * gap
  let sheet_height = rows * panel_height + (rows + 1) * gap
  let border = b'\xDC'
  let sheet : Array[Byte] = []
  for _ in 0..<(sheet_width * sheet_height) {
    sheet.push(border)
  }
  for index, panel in panels {
    let row = index / columns
    let column = index % columns
    let left = gap + column * (panel_width + gap)
    let top = gap + row * (panel_height + gap)
    for y in 0..<panel.1 {
      for x in 0..<panel.0 {
        sheet[(top + y) * sheet_width + left + x] = panel.2[y * panel.0 + x]
      }
    }
  }
  write_png(output, sheet_width, sheet_height, sheet)
  println(
    "wrote \{output} (\{sheet_width}x\{sheet_height}, \{panels.length()} panels, \{sheet.length()} gray bytes)",
  )
}
