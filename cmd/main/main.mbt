///|
/// Node 同时传入解释器和脚本名，其他目标只传入程序名。
#cfg(target="js")
const ArgStart : Int32 = 2

///|
#cfg(not(target="js"))
const ArgStart : Int32 = 1

///|
fn main {
  let args = @env.args()
  if args.length() <= ArgStart {
    return demo()
  }
  let option = args[ArgStart]
  if (option == "--help" || option == "-h") && args.length() == ArgStart + 1 {
    println("用法：moon run cmd/main -- '<采样 JSON>'")
    println(
      "对照：moon run cmd/main -- --compare <预算行数> '<采样 JSON>'",
    )
    println(
      "示例：moon run cmd/main -- --compare 24 \"$(cat examples/kitchen.json)\"",
    )
    println(
      "无参数运行演示。采样 JSON 需包含 ticks、lanes 和 limits。",
    )
    return
  }
  let answer = if option == "--compare" && args.length() != ArgStart + 3 {
    Err(
      "--compare 需要两个参数：非负整数预算行数和一个采样 JSON 对象",
    )
  } else if option == "--compare" {
    compare_plans(args[ArgStart + 1], args[ArgStart + 2])
  } else if option[:].has_prefix("-") {
    Err("选项或参数不正确，请使用 --help 查看用法")
  } else if args.length() == ArgStart + 1 {
    export_signals(args[ArgStart])
  } else {
    Err(
      "导出或复核只接受一个 JSON 参数，请使用 --help 查看用法",
    )
  }
  match answer {
    Ok(out) => println(out.stringify())
    Err(message) => {
      println(({ "error": Json(message) } : Json).stringify())
      @env.exit(2)
    }
  }
}

///|
/// 传感器在中间断开过一次。每 16 个样本等距取点会同时漏掉正负峰。
fn demo() -> Unit {
  let multi = @viewpick.signals(
    [0L, 1L, 2L, 3L, 4L, 5L, 6L],
    [[10, 11, 12, 13, 14, 15, 16], [0, 4, 8, 6, 4, 2, 0]],
    [0, 0],
  ).unwrap()
  let plan = multi.minimum().unwrap()
  let bad = multi.audit([[0, 6]]).unwrap().unwrap()
  guard multi.audit(plan).unwrap() == None && plan == [[0, 2, 6]] else {
    abort("同步抽样失败")
  }
  let kept = plan[0].map(k => k.to_string()).join(", ")
  println(
    "两通道零误差：7 行保留下标 [\{kept}]；只留首尾会在通道 \{bad.channel+1} 第 \{bad.error.at+1} 行超限",
  )
  let raw : Array[@viewpick.Point] = Array::makei(8192, i => {
    let value = match i {
      1203 => 680.0
      5287 => -410.0
      _ => (i % 23).to_double()
    }
    { x: 1700000000000000000L + i.to_int64() * 1000L, y: value, }
  })
  let samples = @viewpick.series(raw, breaks=[4096]).unwrap()
  let start = raw[0].x
  let end = raw[8191].x
  let columns = samples.index().envelope(start, end, 128).unwrap()
  let report = samples.plan(start, end, 160, pins=[1203, 5287]).unwrap()
  let peaks = columns[0].contains(1203) && columns[1].contains(5287)
  let alarms = report[0].contains(1203) && report[1].contains(5287)
  let size = report[0].length() + report[1].length()
  guard peaks && alarms && size == 160 && columns.length() == 2 else {
    abort("保真校验失败")
  }
  println(
    "输入 \{raw.length()} 点，按 128 像素列输出 \{columns[0].length()+columns[1].length()} 点，保留 \{columns.length()} 段",
  )
  println(
    "两个峰值均保留：\{peaks}，导出 \{size} 点，告警下标 1203、5287 均可回查：\{alarms}",
  )
}
