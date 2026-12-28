///|
test "纳秒时间戳保持精度，断点后的下标仍按原始输入计" {
  let result = export_signals(
    (
      #|{"ticks":["1700000000000000000","1700000000000000001","1700000000000000002","0","1"],"lanes":[[0,1,2,3,4]],"limits":[0],"breaks":[3]}
    ),
  ).unwrap()
  assert_true(
    result ==
    { "rows": [[0, 2], [3, 4]], "kept": 4, "valid": true, "violation": null },
  )
}

///|
test "复核模式保留不合格方案，报告精确分数" {
  let result = export_signals(
    (
      #|{"ticks":["0","1","3"],"lanes":[[0,3,4]],"limits":[1],"rows":[[0,2]]}
    ),
  ).unwrap()
  assert_true(
    result ==
    {
      "rows": [[0, 2]],
      "kept": 2,
      "valid": false,
      "violation": {
        "channel": 0,
        "range": [0, 2],
        "at": 1,
        "numerator": "5",
        "denominator": "3",
      },
    },
  )
}

///|
test "拒绝缺失强制点、无效时间戳、拼错的可选参数和格式错误" {
  for
    text in [
      (
        #|{"ticks":["0","1","2"],"lanes":[[1,2,3]],"limits":[1],"pins":[1],"rows":[[0,2]]}
      ),
      (
        #|{"ticks":[0],"lanes":[[1]],"limits":[1]}
      ),
      (
        #|{"ticks":["0"],"lanes":[[1]],"limits":[1],"pin":[0]}
      ),
      (
        #|{"ticks":["0"],"lanes":[[1]],"limits":[1],"rows":null}
      ),
      (
        #|{"ticks":[],"lanes":[[]],"limits":[1],"limits":[2]}
      ),
      "{",
    ] {
    assert_true(export_signals(text) is Err(_))
  }
}
