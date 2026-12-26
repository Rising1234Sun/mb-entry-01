///|
/// 从每个已求解起点向前扩展。每个中间点给允许的斜率添加一个闭区间。
/// 右端点必须精确落在原样本上，只有成为中间点后才允许它使用容差。
fn Signals::solve(
  self : Signals,
  a : Int32,
  b : Int32,
  out : Array[Int32],
) -> Unit {
  if b == a + 1 {
    out.push(b)
    return
  }
  let n = b - a + 1
  let dist = Array::make(n, n + 1)
  let prev = Array::make(n, 0)
  let count = self.lanes.length()
  dist[0] = 0
  let lo = Array::make(count, 0L)
  let hi = Array::make(count, 0L)
  let dl = Array::make(count, 1L)
  let dh = Array::make(count, 1L)
  for i in a..<b {
    if dist[i - a] + 1 >= dist[n - 1] {
      continue
    }
    for j in (i + 1)..<(b + 1) {
      let dt = self.ticks[j] - self.ticks[i]
      let mut ok = true
      let mut empty = false
      for c, xs in self.lanes {
        let dy = (xs[j] - xs[i]).to_int64()
        let eps = self.limits[c].to_int64()
        if j > i + 1 && (dy * dl[c] < lo[c] * dt || dy * dh[c] > hi[c] * dt) {
          ok = false
        }
        if j == i + 1 || (dy - eps) * dl[c] > lo[c] * dt {
          lo[c] = dy - eps
          dl[c] = dt
        }
        if j == i + 1 || (dy + eps) * dh[c] < hi[c] * dt {
          hi[c] = dy + eps
          dh[c] = dt
        }
        if lo[c] * dh[c] > hi[c] * dl[c] {
          empty = true
          break
        }
      }
      if empty {
        break
      }
      if ok && dist[i - a] + 1 < dist[j - a] {
        dist[j - a] = dist[i - a] + 1
        prev[j - a] = i - a
      }
    }
  }
  let reverse = []
  let mut k = n - 1
  while k > 0 {
    reverse.push(a + k)
    k = prev[k]
  }
  while !reverse.is_empty() {
    out.push(reverse.pop().unwrap())
  }
}

///|
/// 在仅保留原始样本、不跨断线、必须经过 pins 的条件下，
/// 求每个通道误差都不超限且保留总点数最少的公共下标集合。
pub fn Signals::minimum(
  self : Signals,
  pins~ : Array[Int32] = [],
) -> Result[Array[Array[Int32]], SignalError] {
  let rows = match anchors(self.runs, pins) {
    Ok(v) => v
    Err(BadPin(i)) => return Err(InvalidPin(i))
    Err(_) => return Err(InvalidPlan)
  }
  let mut quota = 25000000L
  for marks in rows {
    for j in 1..<marks.length() {
      let k = (marks[j] - marks[j - 1]).to_int64()
      let work = k * (k + 1L) / 2L
      if work > quota / self.lanes.length().to_int64() {
        return Err(WorkLimit)
      }
      quota -= work * self.lanes.length().to_int64()
    }
  }
  let result = []
  for marks in rows {
    let ids = [marks[0]]
    for j in 1..<marks.length() {
      self.solve(marks[j - 1], marks[j], ids)
    }
    result.push(ids)
  }
  Ok(result)
}
