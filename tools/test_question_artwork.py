"""Failure-path regression tests for the scalable artwork manifest."""
import json
import tempfile
import unittest
from pathlib import Path
from validate_question_artwork import validate


class ArtworkTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.root = Path(self.temp.name)
        self.resources = self.root / "doparika" / "Resources"
        self.assets = self.root / "doparika" / "Assets.xcassets"
        self.resources.mkdir(parents=True)
        self.assets.mkdir()
        self.write("questions_mountain", [{"id": "00001"}, {"id": "00002", "figure": {}}])
        self.write("questions_sky", [])
        self.write("questions_sea", [])
        self.record = {"id": "00001", "accessibilityDescription": "参考図"}
        self.write("question_artwork", [self.record])
        self.asset("00001")

    def write(self, name, records):
        (self.resources / (name + ".json")).write_text(json.dumps(records), encoding="utf-8")

    def asset(self, qid):
        folder = self.assets / f"question_{qid}.imageset"
        folder.mkdir()
        (folder / "Contents.json").write_text(json.dumps(
            {"images": [{"filename": "image.jpg", "idiom": "universal"}]}))
        (folder / "image.jpg").write_bytes(b"\xff\xd8\xff\xe0")
        return folder

    def test_valid(self):
        self.assertEqual(validate(self.root), (1, []))

    def test_metadata_errors(self):
        self.write("question_artwork", [
            self.record, self.record,
            {"id": "00002", "accessibilityDescription": " "},
            {"id": "99999", "accessibilityDescription": "説明"},
            {"id": "../bad", "accessibilityDescription": "説明"}])
        errors = "\n".join(validate(self.root)[1])
        for expected in ("duplicate artwork ID", "conflict with native figure",
                         "missing accessibility description", "unknown question ID",
                         "invalid artwork ID", "missing artwork asset"):
            self.assertIn(expected, errors)

    def test_orphan_and_bad_files(self):
        folder = self.asset("00003")
        (folder / "image.jpg").unlink()
        (self.assets / "question_WRONG.imageset").mkdir()
        errors = "\n".join(validate(self.root)[1])
        self.assertIn("missing or empty image file", errors)
        self.assertIn("asset missing manifest entry", errors)
        self.assertIn("invalid artwork asset name", errors)


if __name__ == "__main__":
    unittest.main()
