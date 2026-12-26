///|
test "交互缩放和线性扫描逐点一致" {
  let s = @viewpick.series(
    Array::makei(6001, i => {
      x: (i / 4).to_int64(),
      y: ((i * i + 37 * i) % 811).to_double(),
    }),
    breaks=[98, 402, 2103, 3300],
  ).unwrap()
  let cached = s.index()
  for width in [1, 2, 12, 45, 1900, 2147483647] {
    for l in [0L, 20L, 999L, 1500L, 1501L] {
      let r = l + 702L
      assert_true(
        cached.envelope(l, r, width).unwrap() ==
        s.envelope(l, r, width).unwrap(),
      )
    }
  }
  assert_true(
    cached.envelope(2L, 2L, 1).unwrap() == s.envelope(2L, 2L, 1).unwrap(),
  )
  assert_true(cached.envelope(9L, 0L, 5) is Err(BadWindow))
}
