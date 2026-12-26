///|
/// 小规模真值：枚举每列的所有源下标，不调用生产代码的分桶或极值逻辑。
fn simple(
  xs : Array[@viewpick.Point],
  a : Int32,
  b : Int32,
  w : Int32,
) -> Array[Int32] {
  let ids = []
  for c in 0..<w {
    let matches = []
    for i in a..<b {
      let x = xs[i].x.to_int()
      if (x == 100 && c == w - 1) || (x < 100 && x * w / 100 == c) {
        matches.push(i)
      }
    }
    if matches.is_empty() {
      continue
    }
    let mut l = matches[0]
    let mut h = l
    for k in matches {
      if xs[k].y < xs[l].y {
        l = k
      }
      if xs[k].y > xs[h].y {
        h = k
      }
    }
    for j, k in matches {
      if j == 0 || j == matches.length() - 1 || k == l || k == h {
        ids.push(k)
      }
    }
  }
  ids
}

///|
test "两千四百组分段与峰值差分" {
  let mut seed = 117
  for trial in 0..<2400 {
    let n = 4 + trial % 62
    let mut x = 0
    let pts : Array[@viewpick.Point] = []
    for _ in 0..<n {
      seed = (seed * 127 + 19) % 100003
      x += seed % 7
      if x > 100 {
        x = 100
      }
      pts.push({ x: x.to_int64(), y: (seed % 13 - 6).to_double(), })
    }
    let b = 1 + seed % (n - 1)
    let w = 1 + trial % 23
    let expected = [simple(pts, 0, b, w), simple(pts, b, n, w)]
    let s = @viewpick.series(pts, breaks=[b]).unwrap()
    assert_true(s.envelope(0L, 100L, w).unwrap() == expected)
    assert_true(s.index().envelope(0L, 100L, w).unwrap() == expected)
    let budget = 4 + trial % (n - 3)
    let rows = s.plan(0L, 100L, budget).unwrap()
    assert_true(rows[0].length() + rows[1].length() == budget)
    for j, row in rows {
      assert_true(row[0] == (if j == 0 { 0 } else { b }))
      assert_true(row[row.length() - 1] == (if j == 0 { b - 1 } else { n - 1 }))
      for i in 1..<row.length() {
        assert_true(row[i - 1] < row[i])
      }
    }
  }
}

///|
test "坏值、单点、空数据和负预算" {
  assert_true(@viewpick.series([{ x: 1L, y: 0.0 / 0.0, }]) is Err(BadValue(0)))
  assert_true(@viewpick.series([{ x: 1L, y: 1.0e101, }]) is Err(BadValue(0)))
  assert_true(@viewpick.series([{ x: -1L, y: 0.0, }]) is Err(BadTime(0)))
  let s = @viewpick.series([]).unwrap()
  assert_true(s.index().envelope(0L, 0L, 1).unwrap() == [])
  assert_true(s.plan(0L, 1L, -1) is Err(TooFew(0)))
  assert_true(s.plan(0L, 1L, 0).unwrap() == [])
  assert_true(@viewpick.lttb([{ x: 0L, y: 0.0, }], 1).unwrap() == [0])
}
