///|
/// 取整桶边界，使用宽整数使所有后端得到同一分组。
fn boundary(a : Int32, b : Int32, slots : Int32, i : Int32) -> Int32 {
  a + 1 + (i.to_int64() * (b - a - 1).to_int64() / slots.to_int64()).to_int()
}

///|
/// 闭区间 a..b 的内部名额为 slots。坐标相对上一锚点，避免绝对时间的消差。
fn append_inner(
  xs : Array[Point],
  a : Int32,
  b : Int32,
  slots : Int32,
  out : Array[Int32],
) -> Unit {
  if slots == 0 {
    return
  }
  if slots == b - a - 1 {
    for k in (a + 1)..<b {
      out.push(k)
    }
    return
  }
  let mut anchor = a
  for i in 0..<slots {
    let start = boundary(a, b, slots, i)
    let stop = boundary(a, b, slots, i + 1)
    let next = if i + 1 == slots { b + 1 } else { boundary(a, b, slots, i + 2) }
    let p = xs[anchor]
    let mut x = 0.0
    let mut y = 0.0
    for k in stop..<next {
      x += (xs[k].x - p.x).to_double()
      y += xs[k].y - p.y
    }
    let mut winner = start
    let mut best = -1.0
    for k in start..<stop {
      let area = ((xs[k].x - p.x).to_double() * y - (xs[k].y - p.y) * x).abs()
      if area > best {
        best = area
        winner = k
      }
    }
    out.push(winner)
    anchor = winner
  }
}

///|
/// 标准 LTTB。每个输入点均为候选，不跨断线；多段数据请用分段接口。
pub fn lttb(
  points : Array[Point],
  budget : Int32,
) -> Result[Array[Int32], Problem] {
  match series(points) {
    Err(e) => return Err(e)
    Ok(_) => ()
  }
  let n = points.length()
  let least = if n < 2 { n } else { 2 }
  if budget < least {
    return Err(TooFew(least))
  }
  if budget >= n {
    return Ok(Array::makei(n, i => i))
  }
  let out = [0]
  append_inner(points, 0, n - 1, budget - 2, out)
  out.push(n - 1)
  Ok(out)
}
