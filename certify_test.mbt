///|
test "复核同步曲线和指定点" {
  let s = @viewpick.signals([0L, 1L, 2L], [[0, 1, 2], [0, 9, 2]], [0, 1]).unwrap()
  let v = s.audit([[0, 2]]).unwrap().unwrap()
  assert_true(v.channel == 1 && v.error.at == 1 && v.error.numerator == 16L)
  assert_true(s.audit([[0, 1, 2]]).unwrap() == None)
  assert_true(s.audit([[0, 2]], pins=[1]) is Err(InvalidPin(1)))
  assert_true(s.audit([[0, 1]]) is Err(InvalidPlan))
}
