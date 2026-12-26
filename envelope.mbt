///|
/// 在 64 位时间戳上精确求列号，避免先转浮点时相邻点合并；右端点归最后一列。
fn column(t : Int64, span : Int64, width : Int32) -> Int32 {
  if span == 0L {
    return 0
  }
  let n = width.to_int64()
  if t <= 9223372036854775807L / n {
    let q = (t * n / span).to_int()
    return if q >= width { width - 1 } else { q }
  }
  let mut lo = 0
  let mut hi = width
  while lo + 1 < hi {
    let k = lo + (hi - lo) / 2
    let m = k.to_int64()
    let cut = span / n * m + (span % n * m + n - 1L) / n
    if t >= cut {
      lo = k
    } else {
      hi = k
    }
  }
  lo
}

///|
fn emit(
  ids : Array[Int32],
  a : Int32,
  b : Int32,
  low : Int32,
  high : Int32,
) -> Unit {
  ids.push(a)
  let (u, v) = if low < high { (low, high) } else { (high, low) }
  if u > a && u < b {
    ids.push(u)
  }
  if v > u && v > a && v < b {
    ids.push(v)
  }
  if b > a {
    ids.push(b)
  }
}

///|
/// 每段每个非空像素列，按原顺序保留首尾与首次最低、最高点，返回源下标。
pub fn Series::envelope(
  self : Series,
  left : Int64,
  right : Int64,
  width : Int32,
) -> Result[Array[Array[Int32]], Problem] {
  if width <= 0 {
    return Err(BadWidth)
  }
  let windows = match self.window(left, right) {
    Err(e) => return Err(e)
    Ok(a) => a
  }
  let out = []
  let xs = self.points
  for run in windows {
    let ids = []
    let mut a = run.0
    while a < run.1 {
      let c = column(xs[a].x - left, right - left, width)
      let mut low = a
      let mut high = a
      let mut b = a + 1
      while b < run.1 && column(xs[b].x - left, right - left, width) == c {
        if xs[b].y < xs[low].y {
          low = b
        }
        if xs[b].y > xs[high].y {
          high = b
        }
        b += 1
      }
      emit(ids, a, b - 1, low, high)
      a = b
    }
    out.push(ids)
  }
  Ok(out)
}
