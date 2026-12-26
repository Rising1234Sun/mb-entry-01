///|
test "最高点先于最低点且重复" {
  let s = @viewpick.series([
    { x: 0L, y: 1.0, },
    { x: 1L, y: 8.0, },
    { x: 2L, y: 8.0, },
    { x: 3L, y: -9.0, },
    { x: 4L, y: 1.0, },
  ]).unwrap()
  assert_true(s.envelope(0L, 4L, 1).unwrap() == [[0, 1, 3, 4]])
  assert_true(s.envelope(0L, 4L, 2).unwrap() == [[0, 1, 2, 3, 4]])
  assert_true(s.envelope(0L, 4L, 0) is Err(BadWidth))
}

///|
test "同列断线不连接" {
  let s = @viewpick.series(Array::make(9, { x: 9L, y: 0.0, }), breaks=[3, 4]).unwrap()
  assert_true(s.envelope(9L, 9L, 42).unwrap() == [[0, 2], [3], [4, 8]])
}
