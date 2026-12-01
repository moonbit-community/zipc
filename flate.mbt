// Raw DEFLATE (RFC 1951) helpers for ZIP entries.
//
// The archive layer uses the raw DEFLATE codec from `moonbitlang/core`.
//
// Spec: https://www.rfc-editor.org/rfc/rfc1951

///|
/// Compress `data` into a raw DEFLATE stream (no zlib/gzip framing, no checksum).
fn flate_encode(data : Bytes) -> Bytes {
  @flate.deflate_all(data)
}

///|
/// Decompress one exactly framed raw DEFLATE stream, allowing at most
/// `decompressed_size` output bytes. ZIP records both compressed and
/// decompressed sizes, so accepting a valid DEFLATE prefix or growing output
/// past the declared size would violate the entry boundary.
fn flate_decode(
  data : Bytes,
  decompressed_size : Int32,
) -> Bytes raise ZipError {
  if decompressed_size < 0 {
    raise ZipError("invalid decompressed size")
  }
  @flate.inflate_exact(data, max_output_bytes=decompressed_size) catch {
    InflateError(OutputLimitExceeded(..), _) =>
      raise ZipError("decompressed size mismatch")
    InflateError(TrailingData, _) => raise ZipError("inflate: trailing data")
    InflateError(Truncated, _) =>
      raise ZipError("inflate: unexpected end of input")
    InflateError(_, message) => raise ZipError("inflate: \{message}")
  }
}
