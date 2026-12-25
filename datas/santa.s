; Fichier genere par tools/gen_santa.py depuis images bin/SPRITE_PERE_MARCHE.bin
; Ne pas modifier a la main.
	.text
#define SANTA_HEIGHT 80
#define SANTA_MAX_WIDTH 19

#define SANTA_WALK1 0
#define SANTA_WALK2 1
#define SANTA_WALK3 2
#define SANTA_ATTACK 3
#define SANTA_ATTACK2 4

; figures et longueurs de lignes : dans datas/santa.bin (5760 octets), decompresse en $7800
SantaWidth
	.byt 10,10,10,18,19
SantaDataLo
	.byt <$7990,<$7CB0,<$7FD0,<$82F0,<$8890
SantaDataHi
	.byt >$7990,>$7CB0,>$7FD0,>$82F0,>$8890
SantaLenLo
	.byt <$7800,<$7850,<$78A0,<$78F0,<$7940
SantaLenHi
	.byt >$7800,>$7850,>$78A0,>$78F0,>$7940
