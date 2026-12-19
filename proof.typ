// コンビニで試し刷りするための中綴じ面付け。
// A4 横に仕上がりサイズ(塗り足しを落とした A5)を 2 ページずつ並べる。
// 両面・短辺とじで刷り、重ねて二つ折りにすると A5 の冊子になる。
// 一番外側の紙は表紙で、表紙・裏表紙を白黒で刷り、その裏(表2・表3)は白にする。
// カラーで刷ると白黒の数倍の値段になるので、表紙は絵の位置と裁ち落としの確認に留める。
// 表紙の紙は裏が白なので片面で、本文は両面で刷る。設定が違うので --input part= で
// cover(表紙の紙の表だけ)と body(本文の紙を両面分)を別のファイルに書き出す。
// ページ数は main-print.pdf から取れないので、Makefile が --input pages= で渡す。

// 面付けは A5 の本を A4 横に刷る前提。ほかの判型では用紙と並べ方を変える。
// A4 横に 148mm×2 = 296mm を並べるので、プリンタの印刷できない端(4mm 前後)に外側の余白がかかる。
// 余白が小さい組みや裁ち落としの絵がある本では、端が欠けるか縮小される。

#import "cover/dims.typ": trim-w, trim-h, bleed, front-left, back-left
#import "cover/dims.typ": page-w as cover-w

#let src = "main-print.pdf"
#let cover = "cover/cover-proof.jpg"
#let pages = int(sys.inputs.at("pages"))
#let part = sys.inputs.at("part")
#let front-x = front-left
#let back-x = back-left

// 本文は中綴じに要る 4 の倍数に足りない分を白ページにする。奥付を最後のページに残すため、最終ページの手前に入れる。
#let body-total = int(calc.ceil(pages / 4) * 4)
#let body = range(1, pages).map(p => ("body", p)) + (none,) * (body-total - pages) + (("body", pages),)
#let order = (("cover", front-x), none) + body + (none, ("cover", back-x))
#let total = order.len()

#let face(n) = box(width: trim-w, height: trim-h, clip: true, {
  let f = order.at(n - 1)
  if f == none { return }
  let (kind, v) = f
  if kind == "body" {
    place(dx: -bleed, dy: -bleed, image(src, page: v, width: trim-w + bleed * 2))
  } else {
    place(dx: -v, dy: -bleed, image(cover, width: cover-w))
  }
})

#set page(paper: "a4", flipped: true, margin: 0pt)
#set align(center + horizon)

// 紙ごとに (表, 裏)。表は外側の左に後ろのページ、右に前のページを置く。
#let sheets = range(calc.quo(total, 4)).map(i => (
  stack(dir: ltr, face(total - 2 * i), face(2 * i + 1)),
  stack(dir: ltr, face(2 * i + 2), face(total - 2 * i - 1)),
))
#let sides = if part == "cover" { (sheets.first().first(),) } else { sheets.slice(1).flatten() }
#sides.join(pagebreak())
