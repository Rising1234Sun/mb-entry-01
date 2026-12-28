///|
test "收紧到整数边界，少一个千分点就超预算" {
  let d = decode_capture(
    (
      #|{"ticks":["0","1","2"],"lanes":[[1,1,1],[0,7,0]],"limits":[0,10]}
    ),
  ).unwrap()
  let (win, needed) = fit(d, 2).unwrap()
  assert_true(win.scale == 700 && win.limits == [0, 7] && win.rows == [[0, 2]])
  assert_true(needed == Some(3))
  let (exact, tighter) = fit(d, 3).unwrap()
  assert_true(exact.scale == 0 && tighter == None)
}

///|
test "时钟重启、强制点和单点段对全部方案生效" {
  let d = decode_capture(
    (
      #|{"ticks":["0","3","8","9","0","0","2"],"lanes":[[1,2,3,4,1,0,0],[0,1,2,2,0,8,1]],"limits":[1,3],"pins":[2,4,6],"breaks":[4,5]}
    ),
  ).unwrap()
  let (plan, _) = fit(d, 6).unwrap()
  assert_true(plan.rows == [[0, 2, 3], [4], [5, 6]])
  for channel in [None, Some(0), Some(1)] {
    assert_true(baseline(d, plan, channel).unwrap() == plan.rows)
  }
}

///|
test "预算不足报告最低需求，不擅自放宽红线" {
  let s =
    #|{"ticks":["0","1","2"],"lanes":[[0,100,0]],"limits":[99]}
  assert_true(
    compare_plans("2", s).unwrap() ==
    { "fits": false, "budget": 2, "required": 3 },
  )
  for invalid in ["-1", "0.5", "null", "two"] {
    assert_true(compare_plans(invalid, s) is Err(_))
  }
  assert_true(
    compare_plans(
      "2",
      (
        #|{"ticks":["0","1"],"lanes":[[1,2]],"limits":[1],"rows":[[0,1]]}
      ),
    )
    is Err(_),
  )
}

///|
test "等数量单列抽样会漏掉其他通道的峰值" {
  let d = decode_capture(
    (
      #|{"ticks":["0","1","2","3","4"],"lanes":[[0,1,2,3,4],[0,4,8,4,0]],"limits":[0,0]}
    ),
  ).unwrap()
  let (plan, _) = fit(d, 3).unwrap()
  let baseline_ids = baseline(d, plan, Some(0)).unwrap()
  assert_true(plan.rows == [[0, 2, 4]] && baseline_ids == [[0, 1, 4]])
  assert_true(
    evaluate_rows(d, plan.limits, baseline_ids) ==
    { "rows": [[0, 1, 4]], "outside": [0, 2], "peak_ceil": [0, 6] },
  )
}

///|
test "受限预算的小样本逐个容差分界复核" {
  for i in 1..<121 {
    let d : Capture = {
      ticks: [0L, 2L, 6L, 7L, 12L],
      lanes: [[0, i % 8, 4, 0, i % 4], [i % 5, 2, 3, i % 3, 4]],
      limits: [5, 4],
      pins: if i % 2 == 0 {
        Some([2])
      } else {
        None
      },
      breaks: None,
      rows: None,
    }
    let n = 2 + i % 4
    let (best, _) = fit(d, n).unwrap()
    // 5 和 4 的向下取整只在以下档位改变，逐档枚举作为独立检验。
    let mut first = -1
    for s in [0, 200, 250, 400, 500, 600, 750, 800, 1000] {
      if trial(d, s).unwrap().size <= n {
        first = s
        break
      }
    }
    assert_true(
      if first < 0 {
        best.size > n
      } else {
        best.scale == first && best.size <= n
      },
    )
  }
}
