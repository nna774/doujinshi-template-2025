all: build

SOURCES := $(shell find . -name '*.typ' -o -name '*.svg') $(filter-out %-print.png %-print.jpg,$(wildcard images/*.jpg images/*.png))

build: main.pdf

main.pdf: $(SOURCES)
	typst compile main.typ

# 入稿・試し刷り用。本文は白黒で刷るので、白黒で薄くなる図を差し替えて組む(template.typ の print-mode)。
print: main-print.pdf

# 白黒用に差し替える図と写真。記事側で image(print-image("images/〇〇.png")) と書いた画像をここに並べる。
PRINT_IMAGES :=
PRINT_PHOTOS :=
PRINT_FILES := $(PRINT_IMAGES:%=images/%-print.png) $(PRINT_PHOTOS:%=images/%-print.jpg)

# 図ごとの magick の処理は PRINT_OPS_〇〇 に書く。例:
#
# 薄い色の線や灰色の文字が飛ぶ図は、白黒にした上で中間調を濃くする。0.35 まで濃くするとグリッド線もうるさくなった。
#   PRINT_OPS_〇〇 := -colorspace Gray -gamma 0.5
#
# 赤・緑・青で系列を分けた図は、普通に白黒にすると同じような灰色になるので、色ごとに濃さを割り当てる。
# 係数は (R G B 0 0 オフセット) で、灰色の濃さ = R×赤 + G×緑 + B×青 + オフセット(0〜1)。
# 各系列の色と背景色が狙った濃さになるよう連立方程式を解いて決める。凡例の文字も同じ濃さになるので凡例で読み分けられる。
# 面積の大きい系列を薄くすると、ほかの系列が埋もれない。
#   PRINT_OPS_〇〇 := $(call xyz-gray,0.0261 0.4052 0.8105 0 0 -0.2371)
#   (C109Book で X #E74C3C→25、Y #2ECC71→115、Z #3498DB→180、背景 #FAFAFA→250 に解いた係数)
xyz-gray = -color-matrix "$(1) $(1) $(1) 0 0 0 1 0 0 0 0 0 0 1 0 0 0 0 0 0 1" -colorspace Gray

# 写真は白黒にすると色の違いで見えていた境目が同じ灰色に寄るので、局所コントラスト(CLAHE)を上げる。
# CLAHE の効き方は画素数で変わるので、写真ごとに PRINT_WIDTH_〇〇 の幅に縮めてから掛ける(試し刷りで比べた幅に揃える)。
CLAHE_OPS := -colorspace Gray -clahe 25x25%+128+3

main-print-color.pdf: $(SOURCES) $(PRINT_FILES)
	typst compile --input print=1 main.typ $@

# テイズプリントはモノクロ原稿を RGB・CMYK で受け付けないので、残ったカラーの図や絵文字ごとグレースケールにする。
# 図の線と文字がにじまないよう、画像は縮めず可逆で圧縮する。
main-print.pdf: main-print-color.pdf Makefile
	gs -q -o $@ -sDEVICE=pdfwrite -dCompatibilityLevel=1.7 \
	  -sColorConversionStrategy=Gray -dProcessColorModel=/DeviceGray \
	  -dDownsampleColorImages=false -dDownsampleGrayImages=false -dDownsampleMonoImages=false \
	  -dAutoFilterGrayImages=false -dGrayImageFilter=/FlateEncode $<

images/%-print.png: images/%.png Makefile
	magick $< -background white -alpha remove $(PRINT_OPS_$*) $@

# -strip は GPS を含む EXIF を消す。
images/%-print.jpg: images/%.jpg Makefile
	magick $< -auto-orient -strip -resize $(PRINT_WIDTH_$*)x $(CLAHE_OPS) -quality 90 $@

# 表紙。テイズプリントの A5 表紙テンプレートの枠(+330+282)に絵を置き、トンボを上に重ねて統合した入稿用の画像を作る。
# テンプレートは https://www.teis-p.com/html/template_dl.html から落としてリポジトリ直下に置く。
# 版が変わることがあるので git には入れない。ほかの印刷所・判型では、ファイル名と座標と cover/dims.typ を書き換える。
COVER_TEMPLATE := a5表紙350cmyk.psd

cover: cover/cover-flat.png

cover/cover-art.png: cover/cover.typ cover/dims.typ info.typ
	typst compile --root . --format png --ppi 350 $< $@

cover/cover-flat.png: cover/cover-art.png $(COVER_TEMPLATE)
	magick \( '$(COVER_TEMPLATE)[1]' -colorspace sRGB \) $< -geometry +330+282 -composite \
	  \( '$(COVER_TEMPLATE)[2]' -colorspace sRGB \) -geometry +193+37 -composite \
	  -units PixelsPerInch -density 350 -alpha off $@

# 告知・お品書き用の、表1・表4 だけの絵。
front: cover/cover-front.png
back: cover/cover-back.png

cover/cover-%.png: cover/cover.typ cover/dims.typ info.typ
	typst compile --root . --format png --ppi 350 --input part=$* $< $@

# コンビニで試し刷りする中綴じ面付け。A4 横に刷り、表紙は片面、本文は両面・短辺とじ。
# コンビニのプリンタには A5 の用紙が無く、A5 の PDF をそのまま刷ると拡大されて実寸の確認にならない。
# ネットプリントで送る時は容量の上限(10MB)に注意。gs -dPDFSETTINGS=/printer で落とせるが、
# Typst の PDF の透過と既定の色変換が噛み合わずに中身が空になるので -sColorConversionStrategy=RGB が要る。
proof: proof-cover.pdf proof-body.pdf

proof-%.pdf: proof.typ cover/dims.typ main-print.pdf cover/cover-proof.jpg
	typst compile --input part=$* --input pages=$$(pdfinfo main-print.pdf | awk '/^Pages:/ {print $$2}') proof.typ $@

# 試し刷りの表紙は白黒で刷るので、画面で見ても刷り上がりと同じになるようグレーにしておく。
cover/cover-proof.jpg: cover/cover-art.png
	magick $< -colorspace Gray -quality 85 $@

# テイズプリントに送る zip を 入稿/ に作る。make 入稿 ORDER=注文番号 NAME=氏名
# 裏表紙の紹介文が仮置きのまま送らないよう、表紙に TODO が残っていたら止める。
入稿: main-print.pdf cover/cover-flat.png
	@! grep -n 'TODO' cover/cover.typ || { echo '表紙に TODO が残っている'; exit 1; }
	@python3 scripts/nyuko.py '$(ORDER)' '$(NAME)' cover/cover-flat.png main-print.pdf 入稿
	@echo "本文 $$(pdfinfo main-print.pdf | awk '/^Pages:/ {print $$2}') ページ(注文のページ数はこれに表紙の 4 を足す)"

# template.typ は正規表現の文字列で typst プラグインのパースが落ちる上、地の文も無い。
lint:
	python3 scripts/lint.py $(wildcard *.typ)
	npx textlint $(filter-out template.typ,$(wildcard *.typ))

# 意味で使い分けることもある表記の揺れを、どちらの表記も並べて出す。揃えると決めたものは prh.yml に移す。
variants:
	python3 scripts/variants.py $(filter-out template.typ,$(wildcard *.typ))

.PHONY: all build lint variants print cover front back proof 入稿
