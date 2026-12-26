///|
test "多列同一组下标，尖峰列约束直线列" {
  let s = @viewpick.signals(
    [0L, 1L, 2L, 3L, 4L],
    [[4, 5, 6, 7, 8], [0, 3, 6, 3, 0]],
    [0, 0],
  ).unwrap()
  assert_true(s.minimum().unwrap() == [[0, 2, 4]])
  assert_true(s.minimum(pins=[1]).unwrap() == [[0, 1, 2, 4]])
  assert_true(s.minimum(pins=[-1]) is Err(InvalidPin(-1)))
}

///|
test "误差贴边、断线和极限整数" {
  let s = @viewpick.signals(
    [0L, 500000000L, 1000000000L, 0L],
    [[-1000000000, 1000000000, 1000000000, 1]],
    [1000000000],
    breaks=[3],
  ).unwrap()
  let plan = s.minimum().unwrap()
  assert_true(plan == [[0, 2], [3]])
  assert_true(s.audit(plan).unwrap() == None)
  let huge = @viewpick.signals(
    Array::makei(8000, i => i.to_int64()),
    [Array::make(8000, 0)],
    [0],
  ).unwrap()
  assert_true(huge.minimum() is Err(WorkLimit))
}
