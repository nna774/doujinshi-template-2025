all: build

SOURCES := $(shell find . -name '*.typ' -o -name '*.svg') $(wildcard images/*.jpg images/*.png)

build: main.pdf

main.pdf: $(SOURCES)
	typst compile main.typ

# template.typ は正規表現の文字列で typst プラグインのパースが落ちる上、地の文も無い。
lint:
	python3 scripts/lint.py $(wildcard *.typ)
	npx textlint $(filter-out template.typ,$(wildcard *.typ))

.PHONY: all build lint
