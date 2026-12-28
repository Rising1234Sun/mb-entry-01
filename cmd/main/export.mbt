///|
/// 时间戳以十进制字符串传入，避免纳秒级采样经过浮点数后发生碰撞。
#derive(FromJson)
priv struct Capture {
  ticks : Array[Int64]
  lanes : Array[Array[Int32]]
  limits : Array[Int32]
  breaks : Array[Int32]?
  pins : Array[Int32]?
  rows : Array[Array[Int32]]?
}

///|
fn describe(e : @viewpick.SignalError) -> String {
  match e {
    Shape => "通道数、容差数或各列长度不匹配"
    NonIncreasing(i) => "时间戳无效或段内未递增，行 \{i}"
    LevelOutside(j, i) => "读数越界，通道 \{j}，行 \{i}"
    InvalidLimit(j) => "通道 \{j} 的容差越界"
    InvalidCut(i) => "分段起点无效，行 \{i}"
    InvalidPin(i) => "强制保留点无效或缺失，行 \{i}"
    SpanTooLong(i) => "从行 \{i} 开始的时间段跨度过大"
    InvalidPlan =>
      "rows 必须分段列出严格递增的行号并包含各段首尾"
    WorkLimit =>
      "计算量超限，请按实际断点或必要的事件点缩小区间"
  }
}

///|
fn decode_capture(text : String) -> Result[Capture, String] {
  let input = @json.parse(
    text,
    reject_duplicate_keys=true,
    preserve_number_repr=true,
  ) catch {
    _ => return Err("JSON 格式错误或键名重复")
  }
  guard input is Object(fields) else { return Err("需要一个采样对象") }
  for key, v in fields {
    match key {
      "ticks" | "lanes" | "limits" | "breaks" | "pins" | "rows" => ()
      _ => return Err("未知的采样字段 \{key}")
    }
    if v is Null {
      return Err("字段 \{key} 不能为 null")
    }
    if key == "ticks" {
      guard v is Array(times) else {
        return Err("ticks 必须是时间戳数组")
      }
      for i, time in times {
        guard time is String(s) &&
          !s.is_empty() &&
          s.iter().all(c => c.is_ascii_digit()) else {
          return Err(
            "ticks[\{i}] 必须为仅含 0 到 9 的十进制字符串",
          )
        }
      }
    } else if !integer_values(v) {
      return Err("字段 \{key} 只能包含整数")
    }
  }
  let data : Capture = @json.from_json(input) catch {
    _ =>
      return Err(
        "请检查 ticks 字符串数组、lanes 二维整数数组、limits 和可选行号",
      )
  }
  Ok(data)
}

///|
/// 未指定 rows 时生成方案。指定时检查原方案，绝不自动修补遗漏的点。
fn export_signals(text : String) -> Result[Json, String] {
  let data = match decode_capture(text) {
    Ok(v) => v
    Err(e) => return Err(e)
  }
  let pins = data.pins.unwrap_or([])
  let signals = match
    @viewpick.signals(
      data.ticks,
      data.lanes,
      data.limits,
      breaks=data.breaks.unwrap_or([]),
    ) {
    Ok(s) => s
    Err(e) => return Err(describe(e))
  }
  let rows = match data.rows {
    Some(selected) => selected
    None =>
      match signals.minimum(pins~) {
        Ok(selected) => selected
        Err(e) => return Err(describe(e))
      }
  }
  let violation : Json = match signals.audit(rows, pins~) {
    Err(e) => return Err(describe(e))
    Ok(None) => @json.null
    Ok(Some(v)) =>
      {
        "channel": Json(v.channel),
        "range": Json([v.from, v.until]),
        "at": Json(v.error.at),
        "numerator": Json(v.error.numerator),
        "denominator": Json(v.error.denominator),
      }
  }
  let mut kept = 0
  for group in rows {
    kept += group.length()
  }
  Ok({
    "rows": Json(rows),
    "kept": Json(kept),
    "valid": Json(violation is Null),
    "violation": violation,
  })
}
