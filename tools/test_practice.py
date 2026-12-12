"""Read back the shipped JSON independently of build_practice.py."""
import json
from pathlib import Path
import re
import unittest


class QuestionAudit(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        root = Path(__file__).resolve().parents[1] / "doparika" / "Resources"
        cls.questions = {}
        for stage in ("mountain", "sky", "sea"):
            rows = json.loads((root / f"questions_{stage}.json").read_text(encoding="utf-8"))
            for q in rows:
                if q["stage"] != stage or q["id"] in cls.questions:
                    raise ValueError(q["id"])
                cls.questions[q["id"]] = q

    def test_bank(self):
        self.assertTrue({f"{i:05}" for i in range(1, 2006)} <= self.questions.keys())
        prompts = set()
        for key, q in self.questions.items():
            with self.subTest(id=key):
                self.assertRegex(key, r"^[0-9]{5}$")
                self.assertIn(q["subject"], {"chemistry", "biology", "physics", "earth"})
                self.assertIn(q["grade"], (1, 2, 3))
                self.assertNotIn(q["question"].strip(), prompts)
                prompts.add(q["question"].strip())
                for field, limit in [("question", 90), ("explanation", 140)]:
                    self.assertTrue(0 < len(q[field].strip()) <= limit)
                self.assertEqual([c["id"] for c in q["choices"]], ["A", "B"])
                self.assertIn(q["correctChoiceId"], ("A", "B"))
                texts = {c["text"].strip() for c in q["choices"]}
                self.assertEqual(len(texts), 2)
                self.assertTrue(all(0 < len(t) <= 24 for t in texts))
                figure = q.get("figure") or {}
                if figure.get("kind") == "table":
                    width = len(figure["headers"])
                    self.assertTrue(0 < width <= 5 and figure["rows"])
                    self.assertTrue(all(len(r) == width for r in figure["rows"]))
                elif figure.get("kind") == "chart":
                    x, y = ("xs", "ys") if figure["chartType"] == "line" else ("categories", "values")
                    self.assertEqual(len(figure[x]), len(figure[y]))
                    self.assertGreaterEqual(len(figure[x]), 2)

    def test_contrast_pairs(self):
        for i in range(1526, 1766, 2):
            with self.subTest(id=i):
                a, b = [self.questions[f"{j:05}"] for j in (i, i + 1)]
                self.assertEqual(a["practiceGroup"], b["practiceGroup"])
                self.assertEqual(a["stage"], b["stage"])
                self.assertEqual({c["text"] for c in a["choices"]}, {c["text"] for c in b["choices"]})
                answers = {c["text"] for q in (a, b) for c in q["choices"] if c["id"] == q["correctChoiceId"]}
                self.assertEqual(len(answers), 2)

    def test_calculations(self):
        # Substitute both options into the physical relationship using only the
        # displayed quantities. Exactly one choice must fit, including inverse problems.
        products = [
            ("電圧", "電流", "抵抗"), ("電力", "電流", "電圧"), ("距離", "時間", "速さ"),
            ("仕事", "一定の力", "移動距離"), ("質量", "体積", "密度"),
            ("総合倍率", "対物レンズの倍率", "接眼レンズの倍率"), ("電力量", "電力", "使用時間"),
            ("仕事", "平均仕事率", "作動時間"), ("経過時間", "自転回数", "自転周期"),
            ("外から受ける力", "窓の面積", "外側の圧力"), ("移動距離", "速さ", "潜った時間"),
            ("合計個体数", "区画数", "1区画の平均個体数"),
        ]
        sums = [
            ("砂糖水", "水", "砂糖"), ("S波の到着時刻", "初期微動継続時間", "P波の到着時刻"),
            ("観測後の高度", "初めの高度", "高度の増加分"),
            ("全体の質量", "入れた気体の質量", "真空の容器の質量"),
            ("物体の重さ", "糸が引く力", "浮力"), ("初めの海水", "残った海水", "蒸発した水"),
            ("満潮の潮位", "干潮の潮位", "干満差"),
        ]
        for i in range(1766, 2006):
            q = self.questions[f"{i:05}"]
            with self.subTest(id=i):
                given, target = q["question"].split("。")[1].split("のとき、")
                values = {}
                for part in given.split("、"):
                    label, number = part.rsplit("が", 1)
                    values[label] = int(re.match(r"\d+", number)[0])
                valid = []
                for option in q["choices"]:
                    values[target.removesuffix("は？")] = int(re.match(r"\d+", option["text"])[0])
                    rule, = [r for r in products + sums if set(r) == values.keys()]
                    total, a, b = (values[k] for k in rule)
                    if total == (a * b if rule in products else a + b):
                        valid.append(option["id"])
                        self.assertIn("＝" + option["text"] + "です。", q["explanation"])
                self.assertEqual(valid, [q["correctChoiceId"]])


if __name__ == "__main__":
    unittest.main()
