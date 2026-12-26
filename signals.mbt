///|
/// 用于整数传感器的同步保真抽样。每列是一条信号，纵轴单位由调用方选定。
struct Signals {
  ticks : Array[Int64]
  lanes : Array[Array[Int32]]
  limits : Array[Int32]
  runs : Array[(Int32, Int32)]
}

///|
#derive(Eq)
pub(all) enum SignalError {
  Shape
  NonIncreasing(Int32)
  LevelOutside(Int32, Int32)
  InvalidLimit(Int32)
  InvalidCut(Int32)
  InvalidPin(Int32)
  SpanTooLong(Int32)
  InvalidPlan
  WorkLimit
}

///|
/// 每段允许独立时钟，跨度至多十亿个刻度；序列在断点处可重新从零开始。
pub fn signals(
  ticks : Array[Int64],
  lanes : Array[Array[Int32]],
  limits : Array[Int32],
  breaks~ : Array[Int32] = [],
) -> Result[Signals, SignalError] {
  if lanes.is_empty() || lanes.length() != limits.length() {
    return Err(Shape)
  }
  for j, xs in lanes {
    if xs.length() != ticks.length() {
      return Err(Shape)
    }
    if limits[j] < 0 || limits[j] > 1000000000 {
      return Err(InvalidLimit(j))
    }
    for i, v in xs {
      if v < -1000000000 || v > 1000000000 {
        return Err(LevelOutside(j, i))
      }
    }
  }
  let runs = []
  let mut start = 0
  for pos in breaks {
    if pos <= start || pos >= ticks.length() {
      return Err(InvalidCut(pos))
    }
    runs.push((start, pos))
    start = pos
  }
  if start < ticks.length() {
    runs.push((start, ticks.length()))
  }
  for r in runs {
    for i in r.0..<r.1 {
      if ticks[i] < 0L || (i > r.0 && ticks[i] <= ticks[i - 1]) {
        return Err(NonIncreasing(i))
      }
      if ticks[i] - ticks[r.0] > 1000000000L {
        return Err(SpanTooLong(i))
      }
    }
  }
  Ok({
    ticks: ticks.copy(),
    lanes: lanes.map(row => row.copy()),
    limits: limits.copy(),
    runs,
  })
}

///|
/// 线性插值在最差原始样本处的竖向偏差，精确值为 numerator / denominator。
#derive(Eq)
pub(all) struct Deviation {
  at : Int32
  numerator : Int64
  denominator : Int64
}

///|
/// 用交叉相乘复核两个保留样本之间的原始点，无浮点舍入。
pub fn Signals::deviation(
  self : Signals,
  channel : Int32,
  a : Int32,
  b : Int32,
) -> Deviation? {
  if channel < 0 ||
    channel >= self.lanes.length() ||
    a < 0 ||
    b <= a ||
    b >= self.ticks.length() {
    return None
  }
  let mut lo = 0
  let mut hi = self.runs.length()
  while lo < hi {
    let mid = lo + (hi - lo) / 2
    if self.runs[mid].1 <= a {
      lo = mid + 1
    } else {
      hi = mid
    }
  }
  if lo == self.runs.length() || b >= self.runs[lo].1 {
    return None
  }
  let xs = self.lanes[channel]
  let dt = self.ticks[b] - self.ticks[a]
  let dy = (xs[b] - xs[a]).to_int64()
  let mut at = a
  let mut num = 0L
  for i in (a + 1)..<b {
    let d = ((xs[i] - xs[a]).to_int64() * dt -
    dy * (self.ticks[i] - self.ticks[a])).abs()
    if d > num {
      num = d
      at = i
    }
  }
  Some({ at, numerator: num, denominator: dt, })
}
