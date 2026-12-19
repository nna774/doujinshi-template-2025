// 表紙の寸法。cover/cover.typ と試し刷りの proof.typ が読む。
// テイズプリントの A5 表紙テンプレート(a5表紙350cmyk.psd)の枠に合わせてある。ほかの印刷所・判型では書き換える。

// 枠は塗り足し込みで 316×216mm、背幅 14mm 相当。
#let page-w = 316mm
#let page-h = 216mm
#let trim-w = 148mm
#let trim-h = 210mm
#let bleed = 3mm

// 背幅 = 本文用紙の厚み + 表紙用紙の厚み × 2。24p・上質90kg・コート180kg なら 12枚 × 0.13 + 0.18 × 2 ≒ 1.9mm。
// 枠の背(14mm)より薄い時は、絵を枠いっぱいに作って中央に合わせ、余った左右は裁ち落とされる前提にする。
// 背に文字を入れる本ではこの前提は使えない(背の左右に 1mm 以上の余白が要る)。
#let spine = 2mm

#let center-x = page-w / 2
// 左綴じなので、外側の見開きは右が表1、左が表4。
#let front-left = center-x + spine / 2
#let back-left = center-x - spine / 2 - trim-w
#let trim-top = (page-h - trim-h) / 2
// 仕上がり線から内側に取る、文字を置いてよい余白
#let safe = 8mm
