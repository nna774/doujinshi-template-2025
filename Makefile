all: build

SOURCES := $(shell find . -name '*.typ' -o -name '*.svg') $(wildcard images/*.jpg images/*.png)

build: main.pdf

main.pdf: $(SOURCES)
	typst compile main.typ

.PHONY: all build
