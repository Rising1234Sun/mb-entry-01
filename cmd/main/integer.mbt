///|
/// 只处理 JSON 解析器已经确认过语法的数字。先检查原始小数位和指数，
/// 避免极小的非零数、略偏离整数的读数在 Double 舍入后悄悄变成整数。
fn integral_literal(text : String) -> Bool {
  let mut fraction = false
  let mut decimals = 0L
  let mut zeros = 0L
  let mut nonzero = false
  let mut in_exp = false
  let mut negative_exp = false
  let mut power = 0L
  for ch in text {
    if in_exp {
      if ch == '-' {
        negative_exp = true
      } else if ch != '+' && power <= text.length().to_int64() {
        // 指数绝对值一旦超过原文长度，剩余位不再影响整除性。
        power = power * 10L + (ch.to_int() - 48).to_int64()
      }
    } else if ch == 'e' || ch == 'E' {
      in_exp = true
    } else if ch == '.' {
      fraction = true
    } else if ch != '-' {
      if fraction {
        decimals += 1L
      }
      if ch == '0' {
        zeros += 1L
      } else {
        zeros = 0L
        nonzero = true
      }
    }
  }
  let shift = if negative_exp { -power } else { power }
  !nonzero || decimals - zeros <= shift
}

///|
/// 输入中的数组元素只允许精确的整数。具体形状和 Int32 范围再由解码器校验。
fn integer_values(value : Json) -> Bool {
  match value {
    Number(_, repr=Some(raw)) => integral_literal(raw)
    Array(items) => {
      for item in items {
        if !integer_values(item) {
          return false
        }
      }
      true
    }
    _ => false
  }
}
