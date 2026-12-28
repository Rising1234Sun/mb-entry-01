"""按原始时间顺序重放 UCI 374。求解由 MoonBit 完成，这里独立核对输出下标和误差。"""
import csv
import json
import subprocess
import sys
from collections import Counter
from datetime import datetime
from decimal import Decimal, ROUND_HALF_UP
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
DAY = 144
LIMITS = [20, 100]


def read_day(rows):
    dates = [datetime.strptime(r["date"].replace(" ", ""), "%Y-%m-%d%H:%M:%S") for r in rows]
    if any((t - dates[0]).total_seconds() != 600 * i for i, t in enumerate(dates)):
        raise ValueError("日期不连续，不能按十分钟间隔复核")
    lanes = [
        [int((Decimal(r[col]) * 100).to_integral_value(rounding=ROUND_HALF_UP)) for r in rows]
        for col in ("T1", "RH_1")
    ]
    return {"ticks": [str(i * 10) for i in range(DAY)], "lanes": lanes, "limits": LIMITS}


def check(ids, kept, lanes, limits):
    if len(ids) != kept or ids != sorted(set(ids)) or (ids[0], ids[-1]) != (0, DAY - 1):
        raise ValueError("下标、行数或首尾不符合约束")
    # 等间隔采样，直接用左右端点的权重计算插值，无需舍入。
    return [
        sum(
            abs(v[k] * (b - a) - (b - k) * v[a] - (k - a) * v[b]) > eps * (b - a)
            for a, b in zip(ids, ids[1:]) for k in range(a + 1, b)
        )
        for v, eps in zip(lanes, limits)
    ]


def named_methods(out, data):
    """这个示例只接受温度、湿度两列，不能少算或错标任何一个对照。"""
    if len(data["lanes"]) != 2 or len(data["limits"]) != 2:
        raise ValueError("需要 T1 和 RH_1 两个通道及其各自的容差")
    single = out["lttb"]
    channels = [r["channel"] for r in single]
    if channels != [0, 1]:
        raise ValueError(f"单通道对照应按温度、湿度顺序各出现一次，实际为 {channels}")
    return (
        ("同步", out["joint"]), ("均匀", out["uniform"]),
        ("按温度", single[0]["result"]), ("按湿度", single[1]["result"]),
    )


def replay(path):
    with path.open(encoding="utf-8-sig", newline="") as f:
        rows = list(csv.DictReader(f))
    windows, tail = divmod(len(rows), DAY)
    if not windows:
        raise ValueError("不足一个完整窗口")
    counts = Counter()
    for i in range(windows):
        data = read_day(rows[i * DAY:(i + 1) * DAY])
        raw = subprocess.check_output(
            ["moon", "run", "cmd/main", "--target", "js", "--release",
             "--", "--compare", "24", json.dumps(data)], cwd=ROOT,
        )
        out = json.loads(raw)
        if not out["fits"]:
            counts["预算不足窗口"] += 1
            continue
        kept = out["kept"]
        if not 2 <= kept <= 24:
            raise ValueError("行数超出预算")
        counts["可行窗口"] += 1
        counts["保留行"] += kept
        scale = out["per_mille"]
        if not 0 <= scale <= 1000 or out["limits"] != [v * scale // 1000 for v in LIMITS]:
            raise ValueError(f"窗口 {i} 的容差档位不符")
        for name, result in named_methods(out, data):
            ids, = result["rows"]
            if check(ids, kept, data["lanes"], out["limits"]) != result["outside"]:
                raise ValueError(f"窗口 {i} 的 {name} 逐点复算不符")
            counts[name] += sum(check(ids, kept, data["lanes"], LIMITS))
    print(f"完整窗口 {windows}，末尾未纳入 {tail} 行。固定容差复核结果")
    print(json.dumps(counts, ensure_ascii=False))


if __name__ == "__main__":
    if len(sys.argv) != 2:
        sys.exit("用法：python3 examples/check_readings.py data.csv")
    replay(Path(sys.argv[1]))
