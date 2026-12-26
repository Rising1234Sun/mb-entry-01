///|
fn main {
  let s = @viewpick.series([{ x: 0L, y: 3.0, }, { x: 120L, y: 5.0, }], breaks=[
    1,
  ]).unwrap()
  let runs = s.window(0L, 120L).unwrap()
  println("断线后的段数：\{runs.length()}")
}
