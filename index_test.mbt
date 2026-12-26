///|
test "极值跨块重复仍取最早的下标" {
  let s = @viewpick.series(
    Array::makei(1025, i => { x: i.to_int64(), y: (i % 11).to_double(), }),
  ).unwrap()
  let idx = s.index()
  assert_true(idx.extrema(65, 998).unwrap() == (66, 65))
  assert_true(idx.extrema(64, 128).unwrap() == (66, 65))
  assert_true(idx.extrema(1024, 1025).unwrap() == (1024, 1024))
  assert_true(idx.extrema(9, 9) is Err(BadRange))
  assert_true(idx.extrema(-1, 0) is Err(BadRange))
  assert_true(idx.extrema(0, 1026) is Err(BadRange))
}
