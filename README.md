# viewpick

给多路传感器信号选择一组共同的原始采样时刻。允许每个通道单独设置误差上限、指定事件必须保留、重启后断线。可审查任意外部选点，返回发生超限的通道、区间、行号和精确偏差。适合仪表记录归档、设备事件报告和多条曲线同步回放。纯 MoonBit，无外部运行依赖。

## 用自己的数据试一次

在 GitHub 仓库根目录运行。第一条命令导出两路信号的共同下标。第二条命令检查外部给出的首尾两点方案。两条命令都只读取一个 JSON 参数。

```sh
moon run cmd/main -- '{"ticks":["0","1","2","3","4"],"lanes":[[0,1,2,3,4],[0,4,8,4,0]],"limits":[0,0]}'
moon run cmd/main -- '{"ticks":["0","1","2","3","4"],"lanes":[[0,1,2,3,4],[0,4,8,4,0]],"limits":[0,0],"rows":[[0,4]]}'
```

第一条返回 `rows=[[0,2,4]]`、`kept=3` 和 `valid=true`。第二条保留传入的方案，返回 `valid=false`，并在 `violation` 中指出通道 1 的第 2 号采样点超限，偏差为 32/4。所有下标从 0 开始。

- `ticks` 中的每个时间戳都用带引号的十进制整数表示，防止纳秒精度丢失。`lanes` 按通道存放读数，每个通道在 `limits` 中对应一个容差。
- 可选 `breaks` 指定各新段的起始行号，`pins` 指定强制保留的行。传入 `rows` 则逐段检查已有方案。误差分子和分母按 64 位整数的字符串形式返回。
- 数据格式、分段或必选点无效时返回含 `error` 的 JSON 并以非零状态退出。有效输入下的超限结果属于正常诊断。命令行适合小样本，长记录可直接调用以下库接口。

## 以误差为约束的导出

第一路是直线，第二路有一个拐点。如果只看第一路，首尾两个点就够了；对两路共同的零误差要求，必须留下第二路的峰值。

```mbt check
test {
  let data = @viewpick.signals(
    [0L, 1L, 2L, 3L, 4L, 5L, 6L],
    [[10, 11, 12, 13, 14, 15, 16], [0, 4, 8, 6, 4, 2, 0]],
    [0, 0],
  ).unwrap()
  let ids = data.minimum().unwrap()
  assert_true(ids == [[0, 2, 6]])
  assert_true(data.audit(ids).unwrap() == None)
  let witness = data.audit([[0, 6]]).unwrap().unwrap()
  assert_true(witness.channel == 1 && witness.error.at == 2)
}
```

- `signals(ticks, lanes, limits, breaks=...)` 对每段要求非负、严格递增的整数时间，段内跨度不超过十亿个刻度，各段可重新计时。每个通道的值与容差以相同单位表达，绝对值不超过十亿，容差非负。可先将仪表数值按分辨率转为整数。
- `minimum(pins=...)` 在每段首尾和指定点必须保留、只允许保留原始行、相邻保留点间按实际时间做线性插值的条件下，最小化共同保留行数。检查的是原始采样时刻，连续时间信号在采样间发生的变化无法保证。
- `audit(ids, pins=...)` 返回检查到的第一个违规区间和该通道在区间内偏差最大的原始点，误差为分子除以分母。也可单独用 `deviation` 检查一个通道。
- 最坏时间为通道数乘各独立区间长度平方之和。最坏候选通道检查数超过 2,500 万直接返回 WorkLimit。可按真正的事件点分段，最优性相对于给定的分段和锚点成立。大窗实时浏览请用下方的快速预览。
- 已枚举 2,000 组小输入的全部内部点子集，按插值定义独立检查可行性和最少点数。下方的像素级预览与固定预算抽样是独立的辅助接口，不具有同样的数学保证。

## 复现

使用 MoonBit 1.0.0-rc3。在仓库根目录运行

```sh
moon check --target all --deny-warn
moon build --target all
moon test --target all
moon run cmd/main
```

示例构造 8,192 个纳秒时间戳样本。每隔 16 点取样会漏掉第 1203、5287 号峰。128 列包络保留这两处和中间的断线，输出 501 个下标。固定预算导出时标记两处告警，得到恰好 160 个下标。示例用断言复核以上关键性质。

## 复现一个边界场景

一台仪表重启后，第二段时间戳从零开始。两路数据同时导出时还要保留操作员指定的第 5 号事件。分段结果应为 `[[0, 1, 3], [4, 5, 6, 7]]`。第二段若删去第 5 号事件，审查会返回 `InvalidPin(5)`。

在仓库根目录运行 `moon test usage_test.mbt`，核对[输入和预期结果](usage_test.mbt)。该文件包含三个用例。

## 接入

已在 [Mooncakes](https://mooncakes.io/docs/Rising1234Sun/viewpick) 发布 `0.1.0`。在使用方项目根目录运行 `moon add Rising1234Sun/viewpick`，在使用方 `moon.pkg` 的 import 中加入 `"Rising1234Sun/viewpick"`。源码内示例见 `cmd/main`。

```mbt check
test {
  let rows : Array[@viewpick.Point] = [
    { x: 10L, y: 1.0 }, { x: 11L, y: 99.0 }, { x: 12L, y: 2.0 },
    { x: 35L, y: -7.0 }, { x: 40L, y: 0.0 },
  ]
  let s = @viewpick.series(rows, breaks=[3]).unwrap()
  assert_true(s.envelope(10L, 40L, 1).unwrap() == [[0, 1, 2], [3, 4]])
  assert_true(s.plan(10L, 40L, 4, pins=[1]) is Err(TooFew(5)))
}
```

## 选择方式

- 按屏幕宽度展示时用 `s.envelope(left, right, width)`。每段每个非空列按原顺序输出首尾、最早的最低点和最高点，重复下标只出现一次。单次遍历，无需按屏幕宽度分配内存。分段边界可能落在同一列，按段分别计算。
- 频繁缩放时先构建一次 `s.index()`，再调用索引的 `envelope`。按 64 个样本分块建极值树，二分跳过空列。附加空间与块数成正比。每个有数据的列需要对数级查找和至多两个边块的扫描。视窗很小或每点一列时，直接扫描可能更快。
- 附件或报表要求固定点数时选 `s.plan(left, right, budget, pins=[...])`。先分段保首尾和强制锚点，再按内部候选数的累计比例取整分配余量，在每个区间做三角形选点。过小预算返回 TooFew 及最低需要的点数，过大预算只返回实际点数。单段无锚点可直接调用 `lttb`。三角形抽样没有保留全部极值的承诺。

## 边界与验证

- x 是非负 Int64，允许重复且必须非递减。高精度时间先做整数差分。列边界精确取整，最右端属于末列。数值须有限且绝对值不超过 1e100。缺失区间先剔除，再用 breaks 指明新段首点。时间窗左右均包含，返回的区间下标是左闭右开。
- pins 须是严格递增的原始下标，全部落在当前时间窗。无数据返回空结果。不要把不同段直接拼成一条线。示例对已知输入使用 unwrap，业务端请处理 Problem。
- 三角形按样本数分桶，基于 Double 相对坐标，面积并列取最早，极接近的浮点值受舍入影响。它不负责信号重建或统计聚合。
- 测试以枚举分列为独立参照，覆盖 2,400 组重复时间、分段、极值和平局数据，另有跨块极值、长时间戳、无数据、告警和交互缩放回归。

## 参考范围与许可

- [Chart.js 的折线抽稀说明](https://www.chartjs.org/docs/latest/configuration/decimation.html)介绍了在屏幕宽度有限时保留极值的用途，供本库的像素预览场景参考。Chart.js 采用 [MIT 许可](https://github.com/chartjs/Chart.js/blob/master/LICENSE.md)。
- Sveinn Steinarsson 的 [flot-downsample](https://github.com/sveinn-steinarsson/flot-downsample) 提供 LTTB 的论文入口与原型，供固定预算抽样参考。该插件的 [MIT 许可](https://github.com/sveinn-steinarsson/flot-downsample/blob/master/jquery.flot.downsample.js#L1-L22)见源码文件头。

上述参考仅涉及可视化抽样。多通道同步导出与误差复核由本库独立实现。项目未移植或捆绑上述项目的源码，viewpick 的 MoonBit 代码采用 [Apache-2.0](LICENSE)。
