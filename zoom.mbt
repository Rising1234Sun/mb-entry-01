///|
/// 跳过空列；每个实际有样本的列只做一次边界搜索和一次极值查询。
pub fn RangeIndex::envelope(
  self : RangeIndex,
  left : Int64,
  right : Int64,
  width : Int32,
) -> Result[Array[Array[Int32]], Problem] {
  if width <= 0 {
    return Err(BadWidth)
  }
  let windows = match self.data.window(left, right) {
    Err(e) => return Err(e)
    Ok(v) => v
  }
  let out = []
  let xs = self.data.points
  for r in windows {
    let mut a = r.0
    let ids = []
    while a < r.1 {
      let c = column(xs[a].x - left, right - left, width)
      let mut l = a + 1
      let mut h = r.1
      while l < h {
        let k = l + (h - l) / 2
        if column(xs[k].x - left, right - left, width) == c {
          l = k + 1
        } else {
          h = k
        }
      }
      let (low, high) = self.extrema(a, l).unwrap()
      emit(ids, a, l - 1, low, high)
      a = l
    }
    out.push(ids)
  }
  Ok(out)
}
