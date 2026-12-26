///|
/// 决定每段的强制锚点。要求 pins 是严格递增、位于视窗内的源下标。
fn anchors(
  runs : Array[(Int32, Int32)],
  pins : Array[Int32],
) -> Result[Array[Array[Int32]], Problem] {
  let mut p = 0
  let marks = []
  for r in runs {
    let a = [r.0]
    while p < pins.length() && pins[p] < r.1 {
      let k = pins[p]
      if k < r.0 || (p > 0 && k <= pins[p - 1]) {
        return Err(BadPin(k))
      }
      if k > r.0 && k < r.1 - 1 {
        a.push(k)
      }
      p += 1
    }
    if r.1 - r.0 > 1 {
      a.push(r.1 - 1)
    }
    marks.push(a)
  }
  if p < pins.length() {
    return Err(BadPin(pins[p]))
  }
  Ok(marks)
}

///|
/// 保留所有段端点、指定告警点，再按区间可选点数量比例分配剩余名额。
/// 每段独立返回，预算不足时明确给出最小可行值。
pub fn Series::plan(
  self : Series,
  left : Int64,
  right : Int64,
  budget : Int32,
  pins~ : Array[Int32] = [],
) -> Result[Array[Array[Int32]], Problem] {
  let runs = match self.window(left, right) {
    Ok(v) => v
    Err(e) => return Err(e)
  }
  let marks = match anchors(runs, pins) {
    Ok(v) => v
    Err(e) => return Err(e)
  }
  let mut least = 0
  let mut count = 0
  for i, r in runs {
    count += r.1 - r.0
    least += marks[i].length()
  }
  if budget < least {
    return Err(TooFew(least))
  }
  let optional = count - least
  let extra = if budget > count { optional } else { budget - least }
  let mut seen = 0L
  let mut assigned = 0
  let out = []
  for row in marks {
    let ids = [row[0]]
    for i in 1..<row.length() {
      let a = row[i - 1]
      let b = row[i]
      seen += (b - a - 1).to_int64()
      let total = if optional == 0 {
        0
      } else {
        (seen * extra.to_int64() / optional.to_int64()).to_int()
      }
      append_inner(self.points, a, b, total - assigned, ids)
      ids.push(b)
      assigned = total
    }
    out.push(ids)
  }
  Ok(out)
}
