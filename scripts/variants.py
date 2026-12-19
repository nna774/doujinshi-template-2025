#!/usr/bin/env python3
# 意味で使い分けることもあり prh.yml で強制はしない表記の揺れを、どちらの表記も含めて全部並べる。
# どちらに揃えるか決めたものは prh.yml に移す。
import re
import sys

from lint import mask

# (グループ名, [(表記, パターン), ...])。
GROUPS = [
    ("良い/いい/よい", [
        ("良い", re.compile(r"良(?=[いくかけさ])")),
        ("いい", re.compile(r"いい(?!え)")),
        ("よい", re.compile(r"よ(?=い|かっ|けれ|さそう)")),  # 「よく」は頻度の副詞と区別できないので除く
    ]),
]


def main(paths):
    hits = {name: {form: [] for form, _ in forms} for name, forms in GROUPS}
    for path in paths:
        with open(path, encoding="utf-8") as f:
            src = f.read()
        masked = mask(src)
        lines = src.split("\n")
        for name, forms in GROUPS:
            for form, rx in forms:
                for m in rx.finditer(masked):
                    n = masked.count("\n", 0, m.start()) + 1
                    col = m.start() - (masked.rfind("\n", 0, m.start()) + 1)
                    line = lines[n - 1]
                    context = line[max(0, col - 12):col + 12].strip()
                    hits[name][form].append(f"{path}:{n}: {context}")
    for name, forms in hits.items():
        summary = " / ".join(f"{form} {len(locs)}" for form, locs in forms.items())
        print(f"## {name} ({summary})")
        for form, locs in forms.items():
            for loc in locs:
                print(f"  [{form}] {loc}")
        print()


if __name__ == "__main__":
    main(sys.argv[1:])
