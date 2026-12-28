///|
priv struct Trial {
  rows : Array[Array[Int32]]
  size : Int32
  limits : Array[Int32]
  scale : Int32
}

///|
/// 每个通道保留原有单位，缩小整数容差时向下取整，零容差始终为零。
fn trial(d : Capture, scale : Int32) -> Result[Trial, String] {
  let limits = d.limits.map(x => {
    (x.to_int64() * scale.to_int64() / 1000L).to_int()
  })
  let s = match
    @viewpick.signals(d.ticks, d.lanes, limits, breaks=d.breaks.unwrap_or([])) {
    Ok(v) => v
    Err(e) => return Err(describe(e))
  }
  let rows = match s.minimum(pins=d.pins.unwrap_or([])) {
    Ok(v) => v
    Err(e) => return Err(describe(e))
  }
  let mut size = 0
  for group in rows {
    size += group.length()
  }
  Ok({ rows, size, limits, scale, })
}

///|
/// 放宽容差不会增加最少行数。保留最后一个不可行档的行数作为证据。
fn fit(d : Capture, budget : Int32) -> Result[(Trial, Int32?), String] {
  let mut best = match trial(d, 1000) {
    Ok(v) => v
    Err(e) => return Err(e)
  }
  if best.size > budget {
    return Ok((best, None))
  }
  let mut low = -1
  let mut needed = None
  while best.scale > low + 1 {
    let mid = (best.scale + low) / 2
    let candidate = match trial(d, mid) {
      Ok(v) => v
      Err(e) => return Err(e)
    }
    if candidate.size <= budget {
      best = candidate
    } else {
      low = mid
      needed = Some(candidate.size)
    }
  }
  Ok((best, needed))
}

///|
/// 常规抽样也使用同样的分段、事件和区间名额，不允许跨告警时刻借用点数。
fn baseline(
  d : Capture,
  plan : Trial,
  channel : Int32?,
) -> Result[Array[Array[Int32]], String] {
  let pins = d.pins.unwrap_or([])
  let mut p = 0
  let out = []
  for group in plan.rows {
    let selected = [group[0]]
    let mut start = 0
    for end in 1..<group.length() {
      let b = group[end]
      while p < pins.length() && pins[p] < b {
        p += 1
      }
      if end + 1 < group.length() && (p == pins.length() || pins[p] != b) {
        continue
      }
      let a = group[start]
      let gaps = end - start
      match channel {
        None =>
          for j in 1..<(gaps + 1) {
            selected.push(
              a + (j.to_int64() * (b - a).to_int64() / gaps.to_int64()).to_int(),
            )
          }
        Some(c) => {
          let points : Array[@viewpick.Point] = Array::makei(b - a + 1, j => {
            x: d.ticks[a + j],
            y: d.lanes[c][a + j].to_double(),
          })
          guard @viewpick.lttb(points, gaps + 1) is Ok(ids) else {
            return Err("单列抽样无法分配名额")
          }
          for j in 1..<ids.length() {
            selected.push(a + ids[j])
          }
        }
      }
      start = end
    }
    out.push(selected)
  }
  Ok(out)
}

///|
/// 逐个原始读数复算。超限计数通过整数交叉相乘得到，仅展示的峰值向上取整。
fn evaluate_rows(
  d : Capture,
  limits : Array[Int32],
  rows : Array[Array[Int32]],
) -> Json {
  let misses = Array::make(limits.length(), 0)
  let peaks = Array::make(limits.length(), 0)
  for group in rows {
    for j in 1..<group.length() {
      let a = group[j - 1]
      let b = group[j]
      let span = d.ticks[b] - d.ticks[a]
      for k in (a + 1)..<b {
        let offset = d.ticks[k] - d.ticks[a]
        for c, y in d.lanes {
          let num = ((y[k] - y[a]).to_int64() * span -
          (y[b] - y[a]).to_int64() * offset).abs()
          if num > limits[c].to_int64() * span {
            misses[c] += 1
          }
          let err = ((num + span - 1L) / span).to_int()
          if err > peaks[c] {
            peaks[c] = err
          }
        }
      }
    }
  }
  { "rows": Json(rows), "outside": Json(misses), "peak_ceil": Json(peaks) }
}

///|
fn compare_plans(cap : String, text : String) -> Result[Json, String] {
  let raw = @json.parse(cap, preserve_number_repr=true) catch {
    _ => return Err("预算必须是非负整数")
  }
  if !integer_values(raw) {
    return Err("预算必须是非负整数")
  }
  let budget : Int32 = @json.from_json(raw) catch {
    _ => return Err("预算必须是非负整数")
  }
  if budget < 0 {
    return Err("预算必须是非负整数")
  }
  let d = match decode_capture(text) {
    Ok(v) => v
    Err(e) => return Err(e)
  }
  if d.rows is Some(_) {
    return Err("对比时请移除 rows，已有方案请用复核模式")
  }
  let (plan, tighter) = match fit(d, budget) {
    Ok(v) => v
    Err(e) => return Err(e)
  }
  if plan.size > budget {
    return Ok({
      "fits": false,
      "budget": Json(budget),
      "required": Json(plan.size),
    })
  }
  let uniform = match baseline(d, plan, None) {
    Ok(v) => v
    Err(e) => return Err(e)
  }
  let single : Array[Json] = []
  // 取第一和最后一个通道作对照，避免对高维数据逐列重复扫描所有通道。
  for c in 0..<d.lanes.length() {
    if c != 0 && c + 1 != d.lanes.length() {
      continue
    }
    let ids = match baseline(d, plan, Some(c)) {
      Ok(v) => v
      Err(e) => return Err(e)
    }
    single.push({
      "channel": Json(c),
      "result": evaluate_rows(d, plan.limits, ids),
    })
  }
  let required = match tighter {
    None => @json.null
    Some(n) => Json(n)
  }
  Ok({
    "fits": true,
    "budget": Json(budget),
    "kept": Json(plan.size),
    "per_mille": Json(plan.scale),
    "limits": Json(plan.limits),
    "tighter_required": required,
    "joint": evaluate_rows(d, plan.limits, plan.rows),
    "uniform": evaluate_rows(d, plan.limits, uniform),
    "lttb": Json(single),
  })
}
