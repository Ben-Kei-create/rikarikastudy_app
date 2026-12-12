"""Reproduce and audit the fixed 01526–02005 expansion. Never renumber existing IDs."""
import argparse
import hashlib
import json
from pathlib import Path

TOOLS = Path(__file__).resolve().parent
RES = TOOLS.parent / "doparika/Resources"
FIRST = 1526
STAGES = ("mountain", "sky", "sea")

# Each exercise has three quantities, z = x op y. Rotate which quantity
# is unknown and use different, mental-arithmetic-friendly measurements.
# Context, quantity labels and units, operation, four x and four y values.
EXERCISES = [
    ("mountain", "physics", 2, "抵抗器", "抵抗:Ω 電流:A 電圧:V", "×", [2,3,4,5], [1,2,3,4]),
    ("mountain", "physics", 2, "直流電源につないだ電熱線", "電圧:V 電流:A 電力:W", "×", [3,6,9,12], [1,2,3,4]),
    ("mountain", "physics", 3, "一定の速さで走る台車", "速さ:m/s 時間:秒 距離:m", "×", [1,2,3,4], [3,4,5,6]),
    ("mountain", "physics", 3, "力の向きに箱を押す実験", "一定の力:N 移動距離:m 仕事:J", "×", [5,10,15,20], [2,3,4,5]),
    ("mountain", "chemistry", 1, "固体の測定", "密度:g/cm³ 体積:cm³ 質量:g", "×", [2,3,4,5], [4,5,6,10]),
    ("mountain", "chemistry", 1, "砂糖を全部溶かした実験", "砂糖:g 水:g 砂糖水:g", "＋", [5,10,15,20], [40,50,60,80]),
    ("mountain", "biology", 1, "顕微鏡での観察", "接眼レンズの倍率:倍 対物レンズの倍率:倍 総合倍率:倍", "×", [5,10,15,20], [4,10,20,40]),
    ("mountain", "earth", 1, "地震発生を0秒とする記録", "P波の到着時刻:秒 初期微動継続時間:秒 S波の到着時刻:秒", "＋", [11,12,13,14], [8,9,10,11]),
    ("sky", "physics", 3, "探査機の等速直線運動", "速さ:km/s 時間:秒 距離:km", "×", [4,5,6,8], [2,3,5,10]),
    ("sky", "physics", 2, "衛星の通信機を一定電力で使用", "電力:W 使用時間:秒 電力量:J", "×", [5,10,20,30], [2,3,4,6]),
    ("sky", "physics", 3, "月面探査車のモーター", "平均仕事率:W 作動時間:秒 仕事:J", "×", [2,4,5,10], [3,5,6,8]),
    ("sky", "earth", 3, "架空の惑星の自転を観測", "自転周期:時間 自転回数:回 経過時間:時間", "×", [6,8,10,12], [2,3,4,5]),
    ("sky", "earth", 3, "東の空で昇る星の観測", "初めの高度:度 高度の増加分:度 観測後の高度:度", "＋", [10,20,25,30], [5,10,15,20]),
    ("sky", "chemistry", 1, "真空の容器に気体を入れて密閉する実験", "真空の容器の質量:g 入れた気体の質量:g 全体の質量:g", "＋", [40,60,80,100], [1,2,3,4]),
    ("sea", "physics", 3, "海中で静止した物体を上から糸でつるす実験", "浮力:N 糸が引く力:N 物体の重さ:N", "＋", [2,4,6,8], [3,5,7,9]),
    ("sea", "physics", 3, "潜水艇の水平な窓に垂直に働く力", "外側の圧力:kPa 窓の面積:m² 外から受ける力:kN", "×", [110,120,150,200], [1,2,3,4]),
    ("sea", "physics", 3, "海中を真下へ一定の速さで進むカメラ", "速さ:m/s 潜った時間:秒 移動距離:m", "×", [1,2,3,5], [10,20,30,40]),
    ("sea", "chemistry", 1, "海水から水だけが蒸発した実験", "蒸発した水:g 残った海水:g 初めの海水:g", "＋", [5,10,15,20], [45,60,75,90]),
    ("sea", "biology", 3, "海底の同じ広さの区画でウニを調査", "1区画の平均個体数:匹 区画数:区画 合計個体数:匹", "×", [2,4,5,6], [3,5,8,10]),
    ("sea", "earth", 3, "同じ港での連続する干潮と満潮の観測（共通の基準面）", "干潮の潮位:cm 干満差:cm 満潮の潮位:cm", "＋", [10,20,30,40], [60,80,100,120]),
]


def contrasts():
    for line in (TOOLS / "question_sources/contrasts.tsv").read_text(encoding="utf-8").splitlines():
        if line.startswith("#"):
            continue
        stage, subject, grade, a, first, b, second, reason = line.split("\t")
        group = " / ".join(sorted([a, b]))
        for clue, right, wrong in [(first, a, b), (second, b, a)]:
            yield stage, subject, int(grade), group, clue + "はどちら？", right, wrong, reason


def calculations():
    for stage, subject, grade, context, specs, op, xs, ys in EXERCISES:
        labels, units = zip(*(spec.split(":") for spec in specs.split()))
        for target in (2, 0, 1):
            # Each set uses a different pairing of measurements.
            for i, x in enumerate(xs):
                y = ys[(i + target) % 4]
                z = x * y if op == "×" else x + y
                values = [x, y, z]
                if target == 2:
                    left, right, sign = 0, 1, op
                else:
                    left, right, sign = 2, 1 - target, "÷" if op == "×" else "−"
                given = "、".join(f"{labels[j]}が{values[j]}{units[j]}" for j in (left, right))
                question = f"{context}。{given}のとき、{labels[target]}は？"
                result = values[target]
                unit = units[target]
                correct = f"{result}{unit}"
                delta = max(1, result // 4)
                other = result + delta if i % 2 == 0 or result <= delta else result - delta
                formula = f"{labels[2]}＝{labels[0]}{op}{labels[1]}"
                reason = f"{formula}です。{labels[target]}は{values[left]}{sign}{values[right]}＝{correct}です。"
                yield stage, subject, grade, context, question, correct, f"{other}{unit}", reason


def generate():
    for n, item in enumerate([*contrasts(), *calculations()], FIRST):
        stage, subject, grade, group, question, correct, wrong, reason = item
        pair = [correct, wrong]
        if hashlib.sha256(question.encode()).digest()[0] % 2:
            pair.reverse()
        yield dict(id=f"{n:05}", stage=stage, grade=grade, subject=subject, difficulty=1,
                   question=question, choices=[dict(id=k, text=t) for k, t in zip("AB", pair)],
                   correctChoiceId="AB"[pair.index(correct)], explanation=reason, practiceGroup=group)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--append", action="store_true", help="append only to an unexpanded bank")
    args = parser.parse_args()
    paths = {s: RES / f"questions_{s}.json" for s in STAGES}
    banks = {s: json.loads(p.read_text(encoding="utf-8")) for s, p in paths.items()}
    expected = list(generate())
    if len(expected) != 480:
        parser.error("The fixed expansion must have exactly 480 questions.")
    if args.append:
        if not __debug__:
            parser.error("Run without -O to validate before writing.")
        ids = [int(q["id"]) for bank in banks.values() for q in bank]
        if sorted(ids) != list(range(1, FIRST)):
            parser.error("Expected the unexpanded bank with IDs 00001–01525.")
        for q in expected:
            banks[q["stage"]].append(q)
    seen, prompts = {}, set()
    for stage, bank in banks.items():
        for q in bank:
            key = q["id"]
            assert key.isdigit() and len(key) == 5 and key not in seen and stage == q["stage"], key
            assert q["question"].strip() and q["question"] not in prompts and q["explanation"].strip(), key
            seen[key] = q
            prompts.add(q["question"])
            assert [c["id"] for c in q["choices"]] == ["A", "B"] and q["correctChoiceId"] in ("A", "B"), key
            texts = {c["text"].strip() for c in q["choices"]}
            assert len(texts) == 2 and "" not in texts, key
            if q.get("practiceGroup"):
                assert len(q["question"]) <= 90 and max(map(len, texts)) <= 24 and len(q["explanation"]) <= 140, q
        print(stage, len(bank))
    for q in expected:
        assert seen[q["id"]] == q, q["id"]
    if args.append:
        for stage, path in paths.items():
            path.write_text(json.dumps(banks[stage], ensure_ascii=False, indent=2), encoding="utf-8")


if __name__ == "__main__":
    main()
