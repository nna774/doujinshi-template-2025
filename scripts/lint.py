#!/usr/bin/env python3
# 原稿を kmc-jp/bushi-template2 の校正規約 (kiji/kousei.md) のうち機械的に判定できるものに照らす。
import re
import sys

CJK = r"[\u3000-\u30ff\u3400-\u9fff\uff01-\uff60]"

# 違反を報告する行に `// lint <ID>: ok` (複数なら `// lint <ID>, <ID>: ok`) と書くとその規則を無視する。
RULES = [
    # 規約の例文「Twitter上に幼女はいない（…）。」から。
    ("twitter-youjo", "句点の後に括弧を置かず「…（…）。」とする", re.compile(r"。\s*[(（]")),
    ("twitter-youjo", "括弧の中を句点で終えず「…（…）。」とする", re.compile(r"。\s*[)）]")),
    ("footnote-position", "脚注番号は句点の前に置く", re.compile(r"。\s*#footnote\b")),
    ("wabun-dash", "和文中のダッシュは二倍ダーシ「――」を使う", re.compile(CJK + r"[ \t]*(?:-{1,3}|[‐–—―−])[ \t]*" + CJK)),
    ("double-dash", "ダーシは「――」と2つ続ける", re.compile(r"(?<!―)―(?!―)")),
    # 型番(ESP32-D0WD)や日付(2026-08-11)を避けるため、前後に英数字・ハイフンが続くものは除く。
    # 空白は改行の候補になり、単位だけが行頭に送られる(「100/2 Hz」が「Hz)」で始まる行になった)。
    ("unit-space", "数と単位の間で改行させない。空白を詰めるか「~」にする",
     re.compile(r"\d[ \t]+(?:[kMG]?Hz|gal|[mµu]?g|[kcm]?m|[mµu]?s|[mk]?V|m?A|dB|[kMG]?B|bit)(?![A-Za-z])")),
    ("range-dash", "数の範囲は en ダッシュ「--」にする", re.compile(r"(?<![A-Za-z0-9_\-/])(?<!\d\.)\d+(?:\.\d+)?-\d+(?:\.\d+)?(?![0-9.\-/])")),
    # 和文で慣れた「〜」も、同じ本で「1--10Hz」と並ぶと使い分けがあるように見えるので揃える。
    ("range-dash", "数の範囲は「〜」でなく en ダッシュ「--」にする。和文の中なら「1から2」と書いてもよい", re.compile(r"\d[ \t]*[〜～][ \t]*\d")),
]
IGNORE = re.compile(r"//\s*lint\s+([\w\-]+(?:\s*,\s*[\w\-]+)*)\s*:\s*ok\b")


def mask(src):
    """コード・コメント・文字列を同じ長さの空白に潰し、行番号を保ったまま地の文だけを残す。"""
    blank = lambda m: re.sub(r"[^\n]", " ", m.group(0))
    src = re.sub(r"```.*?```", blank, src, flags=re.S)
    src = re.sub(r"/\*.*?\*/", blank, src, flags=re.S)
    src = re.sub(r"(?<!:)//[^\n]*", blank, src)
    src = re.sub(r"`[^`\n]*`", blank, src)
    src = re.sub(r'"(?:\\.|[^"\\\n])*"', blank, src)
    return src


def lint(path):
    with open(path, encoding="utf-8") as f:
        src = f.read()
    masked = mask(src)
    lines = src.split("\n")
    found = 0
    for rule_id, message, rx in RULES:
        for m in rx.finditer(masked):
            n = masked.count("\n", 0, m.end() - 1) + 1
            line = lines[n - 1]
            ignore = IGNORE.search(line)
            if ignore and rule_id in re.split(r"\s*,\s*", ignore.group(1)):
                continue
            print(f"{path}:{n}: {rule_id}: {message}: {line.strip()[:60]}")
            found += 1
    return found


if __name__ == "__main__":
    total = sum(lint(p) for p in sys.argv[1:])
    sys.exit(1 if total else 0)
