///|
/// 当 right 为真时返回等值点之后的下标，否则返回第一个等值点。
fn search(xs : Array[Point], time : Int64, right : Bool) -> Int32 {
  let mut lo = 0
  let mut hi = xs.length()
  while lo < hi {
    let mid = lo + (hi - lo) / 2
    if xs[mid].x < time || (right && xs[mid].x == time) {
      lo = mid + 1
    } else {
      hi = mid
    }
  }
  lo
}

///|
/// 闭时间窗内的分段，返回原始下标的左闭右开区间。重复时间戳全部入选。
pub fn Series::window(
  self : Series,
  left : Int64,
  right : Int64,
) -> Result[Array[(Int32, Int32)], Problem] {
  if left < 0L || right < left {
    return Err(BadWindow)
  }
  let l = search(self.points, left, false)
  let r = search(self.points, right, true)
  let mut lo = 0
  let mut hi = self.runs.length()
  while lo < hi {
    let mid = lo + (hi - lo) / 2
    if self.runs[mid].1 <= l {
      lo = mid + 1
    } else {
      hi = mid
    }
  }
  let out = []
  for i in lo..<self.runs.length() {
    let (a, b) = self.runs[i]
    if a >= r {
      break
    }
    if l < r {
      out.push((if a < l { l } else { a }, if b > r { r } else { b }))
    }
  }
  Ok(out)
}
