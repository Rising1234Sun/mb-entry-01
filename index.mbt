///|
/// 在连续 64 点块上建树，只保存极值下标；避免为每条数据额外存两棵树。
struct RangeIndex {
  data : Series
  tree : Array[(Int32, Int32)]
  base : Int32
}

///|
fn combine(
  xs : Array[Point],
  pair : (Int32, Int32),
  other : (Int32, Int32),
) -> (Int32, Int32) {
  if pair.0 < 0 {
    return other
  }
  if other.0 < 0 {
    return pair
  }
  let (l, h) = pair
  let (a, b) = other
  let low = if xs[l].y < xs[a].y || (xs[l].y == xs[a].y && l < a) {
    l
  } else {
    a
  }
  let high = if xs[h].y > xs[b].y || (xs[h].y == xs[b].y && h < b) {
    h
  } else {
    b
  }
  (low, high)
}

///|
/// O(n) 建立可复用的视窗索引，只有在反复平移、缩放时才需要构建。
pub fn Series::index(self : Series) -> RangeIndex {
  let n = self.points.length()
  let blocks = if n == 0 { 1 } else { 1 + (n - 1) / 64 }
  let mut base = 1
  while base < blocks {
    base *= 2
  }
  let tree = Array::make(2 * base, (-1, -1))
  for i in 0..<n {
    let j = base + i / 64
    tree[j] = combine(self.points, tree[j], (i, i))
  }
  let mut j = base - 1
  while j > 0 {
    tree[j] = combine(self.points, tree[2 * j], tree[2 * j + 1])
    j -= 1
  }
  { data: self, tree, base, }
}

///|
/// 求原数组区间 [start, end) 的首次最低点和首次最高点。跨段时只统计数值。
pub fn RangeIndex::extrema(
  self : RangeIndex,
  start : Int32,
  end : Int32,
) -> Result[(Int32, Int32), Problem] {
  let xs = self.data.points
  if start < 0 || end > xs.length() || start >= end {
    return Err(BadRange)
  }
  let mut a = start
  let mut b = end
  let mut result = (-1, -1)
  while a < b && a % 64 != 0 {
    result = combine(xs, result, (a, a))
    a += 1
  }
  while b > a && b % 64 != 0 {
    b -= 1
    result = combine(xs, result, (b, b))
  }
  let mut l = self.base + a / 64
  let mut r = self.base + b / 64
  while l < r {
    if l % 2 == 1 {
      result = combine(xs, result, self.tree[l])
      l += 1
    }
    if r % 2 == 1 {
      r -= 1
      result = combine(xs, result, self.tree[r])
    }
    l /= 2
    r /= 2
  }
  Ok(result)
}
