///|
test "大整数列边界不溢出" {
  let n = 9223372036854775807L
  assert_true(column(n / 2L, n, 2) == 0)
  assert_true(column(n / 2L + 1L, n, 2) == 1)
  assert_true(column(n, n, 2147483647) == 2147483646)
  assert_true(column(n - 1L, n, 2147483647) == 2147483646)
}
