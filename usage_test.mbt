///|
test "时钟重置后两路传感器的共同锚点分别计算" {
  let s = @viewpick.signals(
    [10L, 12L, 14L, 16L, 0L, 2L, 4L, 6L],
    [[0, 4, 2, 0, 1, 3, 5, 7], [0, 2, 4, 6, 0, 2, 4, 0]],
    [0, 0],
    breaks=[4],
  ).unwrap()
  let rows = s.minimum(pins=[5]).unwrap()
  assert_true(rows == [[0, 1, 3], [4, 5, 6, 7]])
  assert_true(s.audit(rows, pins=[5]).unwrap() == None)
  assert_true(s.audit([[0, 1, 3], [4, 6, 7]], pins=[5]) is Err(InvalidPin(5)))
  let lost = s.audit([[0, 1, 3], [4, 7]]).unwrap().unwrap()
  assert_true(lost.channel == 1 && lost.error.at == 6)
}

///|
test "接近 Int64 上界时，垂直误差和单位容差保持精确" {
  let x = [9223372035854775807L, 9223372035854775808L, 9223372036854775807L]
  let y = [[-1000000000, -999999997, 1000000000]]
  let allow = @viewpick.signals(x, y, [1]).unwrap()
  let strict = @viewpick.signals(x, y, [0]).unwrap()
  assert_true(allow.minimum().unwrap() == [[0, 2]])
  assert_true(strict.minimum().unwrap() == [[0, 1, 2]])
  let d = strict.deviation(0, 0, 2).unwrap()
  assert_true(d.at == 1 && d.numerator == d.denominator)
}

///|
test "相同时间戳首尾重复，横轴取最大值，索引与直接结果相同" {
  let e = 9223372036854775807L
  let s = @viewpick.series(
    [
      { x: 0L, y: 1.0, },
      { x: 0L, y: -2.0, },
      { x: e - 1L, y: 8.0, },
      { x: e, y: 7.0, },
      { x: e, y: 0.0, },
    ],
    breaks=[2],
  ).unwrap()
  let expected = [[0, 1], [2, 4]]
  assert_true(s.envelope(0L, e, 2147483647).unwrap() == expected)
  assert_true(s.index().envelope(0L, e, 2147483647).unwrap() == expected)
  assert_true(s.window(e, e).unwrap() == [(3, 5)])
}
