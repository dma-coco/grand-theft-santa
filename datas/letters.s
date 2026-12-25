; Fichier genere par tools/gen_letters.py depuis images bin/SPRITES_FONTE.bin
; Ne pas modifier a la main.
	.text
#define LETTER_HEIGHT 25
#define LETTER_BYTES 125

#define GLYPH_N 0
#define GLYPH_O 1
#define GLYPH_E 2
#define GLYPH_L 3
#define GLYPH_D0 4
#define GLYPH_D2 5
#define GLYPH_D6 6

; dessins et profils : dans datas/letters.bin (1001 octets), debut de l'intro en $7800
GlyphDataLo
	.byt <$7800,<$788F,<$791E,<$79AD,<$7A3C,<$7ACB,<$7B5A
GlyphDataHi
	.byt >$7800,>$788F,>$791E,>$79AD,>$7A3C,>$7ACB,>$7B5A
GlyphProfLo
	.byt <$787D,<$790C,<$799B,<$7A2A,<$7AB9,<$7B48,<$7BD7
GlyphProfHi
	.byt >$787D,>$790C,>$799B,>$7A2A,>$7AB9,>$7B48,>$7BD7
