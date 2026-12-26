///|
test "闭端点和重复时刻" {
  let s = @viewpick.series(
    [
      { x: 0L, y: 1.0, },
      { x: 5L, y: 1.0, },
      { x: 5L, y: 0.0, },
      { x: 9L, y: 3.0, },
    ],
    breaks=[2],
  ).unwrap()
  assert_true(s.window(5L, 5L).unwrap() == [(1, 2), (2, 3)])
  assert_true(s.window(2L, 4L).unwrap().is_empty())
  assert_true(s.window(9L, 20L).unwrap() == [(3, 4)])
  assert_true(s.window(2L, 1L) is Err(BadWindow))
}
