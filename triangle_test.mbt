///|
test "三角形预算与平局" {
  let pts : Array[@viewpick.Point] = Array::makei(8, i => {
    x: i.to_int64(),
    y: if i == 3 {
      7.0
    } else {
      0.0
    },
  })
  assert_true(@viewpick.lttb(pts, 3).unwrap() == [0, 3, 7])
  assert_true(@viewpick.lttb(pts, 2).unwrap() == [0, 7])
  assert_true(@viewpick.lttb(pts, 1) is Err(TooFew(2)))
  assert_true(@viewpick.lttb(pts, 20).unwrap().length() == 8)
  assert_true(
    @viewpick.lttb(Array::make(8, pts[0]), 4).unwrap() == [0, 1, 4, 7],
  )
}

///|
test "纳秒级日期整体平移不改变选择" {
  let s : Array[@viewpick.Point] = Array::makei(17, i => {
    x: i.to_int64() + 7000000000000000000L,
    y: if i == 8 {
      -12.0
    } else {
      4.0
    },
  })
  assert_true(@viewpick.lttb(s, 3).unwrap() == [0, 8, 16])
  assert_true(@viewpick.lttb([], 0).unwrap() == [])
}
