///|
test "时间戳仅接受非空十进制数字串，两种入口同样校验" {
  for
    bad in [
      "0x10", "0b10", "0o10", "1_6", "+16", "-0", "１６", " 16", "", "1.6e1",
    ] {
    let text = "{\"ticks\":[\"" + bad + "\"],\"lanes\":[[0]],\"limits\":[0]}"
    assert_true(export_signals(text) is Err(_))
    assert_true(compare_plans("1", text) is Err(_))
  }
  assert_true(
    export_signals(
      (
        #|{"ticks":["0001","0002","9223372036854775807"],"lanes":[[0,1,2]],"limits":[0],"breaks":[2]}
      ),
    )
    is Ok(_),
  )
}

///|
test "非整数即使会被浮点舍入也应拒绝，整数等价写法保留" {
  for
    bad in [
      (
        #|{"ticks":["0","1","2"],"lanes":[[0,1.00000000000000001,2]],"limits":[0]}
      ),
      (
        #|{"ticks":["0"],"lanes":[[1]],"limits":[-1e-350]}
      ),
      (
        #|{"ticks":["0"],"lanes":[[1]],"limits":[1],"rows":[[1e-400]]}
      ),
      (
        #|{"ticks":["0"],"lanes":[[1]],"limits":[1],"pins":[1e-400]}
      ),
      (
        #|{"ticks":["0","0"],"lanes":[[1,2]],"limits":[1],"breaks":[1.00000000000000001]}
      ),
    ] {
    assert_true(export_signals(bad) is Err(_))
  }
  let ok =
    #|{"ticks":["0","1"],"lanes":[[-0.0,100e-2]],"limits":[0.00]}
  assert_true(export_signals(ok) is Ok(_))
  for
    cap in [
      "24.0", "1e2", "0.001e+4", "1000e-3", "0.0e-100", "-0", "2.147483647e9",
    ] {
    assert_true(compare_plans(cap, ok) is Ok(_))
  }
  for
    cap in [
      "-1e-350", "0.0000000000000000001", "1.00000000000000001", "2147483648", "1000e-4",
      "10.000001e-1",
    ] {
    assert_true(compare_plans(cap, ok) is Err(_))
  }
}

///|
test "三个通道内有断点和强制点时各对照组沿用共同名额" {
  let text =
    #|{"ticks":["0","1","2","3","4","0","1","2"],"lanes":[[1,2,1,2,1,1,1,1],[1,1,1,1,1,1,1,1],[1,1,1,1,1,2,1,2]],"limits":[2,0,2],"breaks":[5],"pins":[2]}
  let result = compare_plans("5", text).unwrap()
  guard result is Object(fields) && fields["lttb"] is Array(groups) else {
    fail("缺少对照组")
  }
  assert_true(groups.length() == 2 && fields["kept"] == 5)
  for j, item in groups {
    guard item is Object(g) && g["result"] is Object(out) else {
      fail("缺少基线结果")
    }
    assert_true(
      g["channel"] == Json(j * 2) && out["rows"] == [[0, 2, 4], [5, 7]],
    )
  }
}
