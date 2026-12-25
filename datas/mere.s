; Fichier genere par tools/gen_mere.py depuis images bin/SPRITE_MERE_MARCHE_ZA_O0_L0_40x200.bin
; Figures retournees en miroir (elle marche vers la gauche). Ne pas modifier a la main.
	.text
#define MERE_HEIGHT 81
#define MERE_MAX_WIDTH 11

; figures : dans datas/mere.bin (2592 octets), decompresse en $7800
MereWidth
	.byt 11,10,11
MereDataLo
	.byt <$7800,<$7B7B,<$7EA5
MereDataHi
	.byt >$7800,>$7B7B,>$7EA5
