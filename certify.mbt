///|
/// 可复核的超限位置。from 和 until 均为保留的原始下标。
#derive(Eq)
pub(all) struct Violation {
  channel : Int32
  from : Int32
  until : Int32
  error : Deviation
}

///|
/// 按段、保留区间和通道的顺序返回第一个超限区间。结果 None 表示所有通道均合格。
pub fn Signals::audit(
  self : Signals,
  ids : Array[Array[Int32]],
  pins~ : Array[Int32] = [],
) -> Result[Violation?, SignalError] {
  if ids.length() != self.runs.length() {
    return Err(InvalidPlan)
  }
  let mut k = 0
  for i, row in ids {
    let r = self.runs[i]
    if row.is_empty() || row[0] != r.0 || row[row.length() - 1] != r.1 - 1 {
      return Err(InvalidPlan)
    }
    for j, p in row {
      if j > 0 && p <= row[j - 1] {
        return Err(InvalidPlan)
      }
      if k < pins.length() && pins[k] == p {
        k += 1
      }
    }
  }
  if k < pins.length() {
    return Err(InvalidPin(pins[k]))
  }
  for row in ids {
    for j in 1..<row.length() {
      let a = row[j - 1]
      let b = row[j]
      for c, limit in self.limits {
        let err = self.deviation(c, a, b).unwrap()
        if err.numerator > err.denominator * limit.to_int64() {
          return Ok(Some({ channel: c, from: a, until: b, error: err, }))
        }
      }
    }
  }
  Ok(None)
}
