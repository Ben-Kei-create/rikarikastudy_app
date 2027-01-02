"""Validate the illustration manifest against the real question banks and Xcode catalog.
Run from any directory: python3 tools/validate_question_artwork.py
Scientific accuracy and answer-neutrality require separate visual QA.
"""
import json
import re
import sys
from pathlib import Path

ID = re.compile(r"[0-9]{5}")
ASSET = re.compile(r"question_([0-9]{5})\.imageset$")
STAGES = ("mountain", "sky", "sea")


def validate(root: Path):
    resources = root / "doparika" / "Resources"
    assets = root / "doparika" / "Assets.xcassets"
    errors = []
    questions = {}
    for stage in STAGES:
        bank = json.loads((resources / f"questions_{stage}.json").read_text(encoding="utf-8"))
        for question in bank:
            qid = question["id"]
            if qid in questions:
                errors.append(f"duplicate question bank ID: {qid}")
            questions[qid] = question

    records = json.loads((resources / "question_artwork.json").read_text(encoding="utf-8"))
    if not isinstance(records, list):
        return 0, ["manifest must be a JSON array"]
    ids = set()
    for record in records:
        if not isinstance(record, dict) or set(record) != {"id", "accessibilityDescription"}:
            errors.append("manifest entry must contain only id and accessibilityDescription")
            continue
        qid = record["id"]
        description = record["accessibilityDescription"]
        if not isinstance(qid, str) or not ID.fullmatch(qid):
            errors.append(f"invalid artwork ID: {qid!r}")
            continue
        if qid in ids:
            errors.append(f"duplicate artwork ID: {qid}")
        ids.add(qid)
        if qid not in questions:
            errors.append(f"unknown question ID: {qid}")
        elif questions[qid].get("figure") is not None:
            errors.append(f"conflict with native figure: {qid}")
        if not isinstance(description, str) or not description.strip():
            errors.append(f"missing accessibility description: {qid}")

    folders = set()
    for folder in sorted(assets.glob("question_*")):
        match = ASSET.fullmatch(folder.name)
        if not match or not folder.is_dir():
            errors.append(f"invalid artwork asset name: {folder.name}")
            continue
        qid = match[1]
        folders.add(qid)
        try:
            contents = json.loads((folder / "Contents.json").read_text(encoding="utf-8"))
            images = contents["images"]
            if not isinstance(images, list) or len(images) != 1:
                raise ValueError("exactly one universal image is required")
            entry = images[0]
            if entry.get("idiom") != "universal":
                raise ValueError("image idiom must be universal")
            filename = entry["filename"]
            if filename not in ("image.jpg", "image.jpeg", "image.png"):
                raise ValueError("filename must be image.jpg, image.jpeg, or image.png")
            image = folder / filename
            if not image.is_file() or image.stat().st_size == 0:
                raise ValueError(f"missing or empty image file: {filename}")
            with image.open("rb") as source:
                header = source.read(8)
            if filename.endswith(".png"):
                if header != b"\x89PNG\r\n\x1a\n":
                    raise ValueError("file does not have a PNG signature")
            elif not header.startswith(b"\xff\xd8\xff"):
                raise ValueError("file does not have a JPEG signature")
            expected = {"Contents.json", filename}
            if {item.name for item in folder.iterdir()} != expected:
                raise ValueError("unexpected file in imageset")
        except (OSError, ValueError, TypeError, KeyError, AttributeError) as error:
            errors.append(f"{folder.name}: {error}")

    errors.extend(f"missing artwork asset: question_{qid}" for qid in sorted(ids - folders))
    errors.extend(f"asset missing manifest entry: question_{qid}" for qid in sorted(folders - ids))
    return len(ids), errors


if __name__ == "__main__":
    try:
        count, errors = validate(Path(__file__).resolve().parents[1])
    except (OSError, ValueError, TypeError, KeyError) as error:
        print(f"Artwork validation failed: {error}", file=sys.stderr)
        sys.exit(1)
    if errors:
        print("\n".join(errors), file=sys.stderr)
        sys.exit(1)
    print(f"Validated {count} question illustrations and their metadata.")
