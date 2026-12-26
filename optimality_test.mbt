///|
/// 独立真值：枚举所有内部点子集，直接按线性插值定义逐点检查每个通道。
fn feasible(
  x : Array[Int64],
  ys : Array[Array[Int32]],
  eps : Array[Int32],
  ids : Array[Int32],
) -> Bool {
  for k in 1..<ids.length() {
    let a = ids[k - 1]
    let b = ids[k]
    for c, y in ys {
      for j in (a + 1)..<b {
        let actual = y[j].to_int64() * (x[b] - x[a])
        let estimate = y[a].to_int64() * (x[b] - x[j]) +
          y[b].to_int64() * (x[j] - x[a])
        if (actual - estimate).abs() > eps[c].to_int64() * (x[b] - x[a]) {
          return false
        }
      }
    }
  }
  true
}

///|
test "两千组多通道不规则采样与全部子集逐一比较最少点数" {
  let mut seed = 103
  fn pick(bound : Int32) -> Int32 {
    seed = (seed * 257 + 29) % 65521
    seed % bound
  }
  for i in 0..<2000 {
    let n = 3 + pick(8)
    let mut tick = 0L
    let x : Array[Int64] = []
    for _ in 0..<n {
      tick += (1 + pick(7)).to_int64()
      x.push(tick)
    }
    let y = Array::makei(1 + pick(3), _ => Array::makei(n, _ => pick(17) - 8))
    let eps = Array::makei(y.length(), _ => pick(15))
    let pins = if i % 2 == 0 { [1 + pick(n - 2)] } else { [] }
    let sample = @viewpick.signals(x, y, eps).unwrap()
    let answer = sample.minimum(pins~).unwrap()[0]
    assert_true(feasible(x, y, eps, answer))
    assert_true(sample.audit([answer], pins~).unwrap() == None)
    let mut best = n
    for mask in 0..<(1 << (n - 2)) {
      let ids = [0]
      for k in 1..<(n - 1) {
        if (mask & (1 << (k - 1))) != 0 {
          ids.push(k)
        }
      }
      ids.push(n - 1)
      if !pins.is_empty() && !ids.contains(pins[0]) {
        continue
      }
      if ids.length() < best && feasible(x, y, eps, ids) {
        best = ids.length()
      }
    }
    assert_true(answer.length() == best)
  }
}
