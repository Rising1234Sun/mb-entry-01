///|
test "输入快照和断点" {
  let a : Array[@viewpick.Point] = [
    { x: 1L, y: 2.0, },
    { x: 1L, y: 3.0, },
    { x: 3L, y: 2.0, },
  ]
  let s = @viewpick.series(a, breaks=[1]).unwrap()
  a[0] = a[2]
  assert_true(s.segments() == [(0, 1), (1, 3)])
  assert_true(s.sample(0).unwrap().x == 1L)
  assert_true(s.sample(3) == None)
}

///|
test "拒绝逆序和无效断点" {
  let a : Array[@viewpick.Point] = [{ x: 2L, y: 0.0, }, { x: 1L, y: 3.0, }]
  assert_true(@viewpick.series(a) is Err(_))
  assert_true(@viewpick.series([a[0]], breaks=[1]) is Err(_))
  assert_true(@viewpick.series([]).unwrap().segments().is_empty())
}
