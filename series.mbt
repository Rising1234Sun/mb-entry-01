///|
/// x 是非负整数时间戳，同一时间的样本按输入顺序保留。
#derive(Eq)
pub(all) struct Point {
  x : Int64
  y : Double
}

///|
#derive(Eq)
pub(all) enum Problem {
  BadTime(Int32)
  BadValue(Int32)
  BadBreak(Int32)
  BadWindow
  BadWidth
  TooFew(Int32)
  BadPin(Int32)
  BadRange
}

///|
/// 只读快照。每个区间左闭右开，区间之间禁止连线。
struct Series {
  points : Array[Point]
  runs : Array[(Int32, Int32)]
}

///|
/// breaks 给出断线后的首个原数组下标，须严格递增且位于数组内部。
pub fn series(
  points : Array[Point],
  breaks~ : Array[Int32] = [],
) -> Result[Series, Problem] {
  for i, p in points {
    if p.x < 0L || (i > 0 && p.x < points[i - 1].x) {
      return Err(BadTime(i))
    }
    if !p.y.is_finite() || p.y.abs() > 1.0e100 {
      return Err(BadValue(i))
    }
  }
  let runs = []
  let mut start = 0
  for b in breaks {
    if b <= start || b >= points.length() {
      return Err(BadBreak(b))
    }
    runs.push((start, b))
    start = b
  }
  if start < points.length() {
    runs.push((start, points.length()))
  }
  Ok({ points: points.copy(), runs, })
}

///|
pub fn Series::segments(self : Series) -> Array[(Int32, Int32)] {
  self.runs.copy()
}

///|
pub fn Series::sample(self : Series, index : Int32) -> Point? {
  self.points.get(index)
}
