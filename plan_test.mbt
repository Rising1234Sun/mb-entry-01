///|
test "三段与告警的最少名额" {
  let s = @viewpick.series(
    Array::makei(21, i => { x: i.to_int64(), y: i.to_double(), }),
    breaks=[6, 7],
  ).unwrap()
  let keep = [1, 3, 6, 9, 17]
  assert_true(s.plan(1L, 17L, 6, pins=keep) is Err(TooFew(7)))
  assert_true(
    s.plan(1L, 17L, 7, pins=keep).unwrap() == [[1, 3, 5], [6], [7, 9, 17]],
  )
  assert_true(s.plan(1L, 17L, 7, pins=[1, 1]) is Err(BadPin(1)))
  assert_true(s.plan(1L, 17L, 7, pins=[18]) is Err(BadPin(18)))
  for b in 7..<18 {
    let rows = s.plan(1L, 17L, b, pins=keep).unwrap()
    assert_true(rows[0].length() + rows[1].length() + rows[2].length() == b)
    assert_true(rows[0].contains(3) && rows[2].contains(9))
  }
}
