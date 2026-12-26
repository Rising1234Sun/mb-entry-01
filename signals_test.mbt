///|
test "大时间戳的误差证据精确到分数" {
  let t = 9000000000000000000L
  let xs = [0, 2, 3]
  let s = @viewpick.signals([t, t + 1L, t + 4L], [xs], [1]).unwrap()
  xs[1] = 0
  assert_true(
    s.deviation(0, 0, 2) == Some({ at: 1, numerator: 5L, denominator: 4L, }),
  )
  assert_true(s.deviation(2, 0, 2) == None)
}

///|
test "重置时钟有断点时合法" {
  assert_true(
    @viewpick.signals([1L, 1L], [[0, 1]], [0]) is Err(NonIncreasing(1)),
  )
  let s = @viewpick.signals([8L, 0L], [[0, 1]], [0], breaks=[1]).unwrap()
  assert_true(s.deviation(0, 0, 1) == None)
  assert_true(
    @viewpick.signals([0L, 1000000001L], [[0, 1]], [1]) is Err(SpanTooLong(1)),
  )
  assert_true(
    @viewpick.signals([0L], [[1000000001]], [1]) is Err(LevelOutside(0, 0)),
  )
  assert_true(@viewpick.signals([0L], [[]], [0]) is Err(Shape))
}
