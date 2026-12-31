import csv
import json
import os

ROOT = os.path.join(os.path.dirname(__file__), "..")

def csv_to_json(csv_path, json_path):
    with open(csv_path, newline="", encoding="utf-8") as f:
        rows = list(csv.DictReader(f))
    with open(json_path, "w", encoding="utf-8") as f:
        json.dump(rows, f, ensure_ascii=False, indent=2)
    print(f"Written {len(rows)} rows -> {json_path}")

csv_to_json(os.path.join(ROOT, "artists.csv"),       os.path.join(ROOT, "artists.json"))
csv_to_json(os.path.join(ROOT, "topic-artists.csv"), os.path.join(ROOT, "topic-artists.json"))
