#!/bin/sh
# Prints a vivid accent colour (#rrggbb) picked from the image given as $1.
img="$1"
[ -f "$img" ] || exit 1

if command -v magick >/dev/null 2>&1; then im="magick"; else im="convert"; fi

$im "${img}[0]" -resize 120x120 -colors 12 -depth 8 -format %c histogram:info:- 2>/dev/null |
awk '
function hex2dec(h,   i, v) {
    h = tolower(h); v = 0
    for (i = 1; i <= length(h); i++) v = v * 16 + index("0123456789abcdef", substr(h, i, 1)) - 1
    return v
}
{
    count = $1; sub(":", "", count)
    if (substr($3, 1, 1) != "#") next
    hex = substr($3, 2, 6)
    r = hex2dec(substr(hex, 1, 2)) / 255
    g = hex2dec(substr(hex, 3, 2)) / 255
    b = hex2dec(substr(hex, 5, 2)) / 255
    max = r; if (g > max) max = g; if (b > max) max = b
    min = r; if (g < min) min = g; if (b < min) min = b
    sat = (max == 0) ? 0 : (max - min) / max
    # favour saturated, reasonably bright colours that cover a fair part of the image
    score = (count + 0) ^ 0.5 * sat * sat * (max > 0.35 ? 1 : max / 0.35)
    if (score > best) { best = score; bestr = r; bestg = g; bestb = b }
}
END {
    if (best == 0) { print "#8ab4f8"; exit }
    # lift dark colours so the accent stays readable on the dark bar
    m = bestr; if (bestg > m) m = bestg; if (bestb > m) m = bestb
    k = (m < 0.65) ? 0.65 / m : 1
    r = bestr * k; g = bestg * k; b = bestb * k
    if (r > 1) r = 1; if (g > 1) g = 1; if (b > 1) b = 1
    printf "#%02x%02x%02x\n", r * 255 + 0.5, g * 255 + 0.5, b * 255 + 0.5
}'
