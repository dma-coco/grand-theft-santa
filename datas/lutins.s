; Fichier genere par tools/gen_lutins.py depuis images bin/SPRITES_LUTINS_ZA_O0_L0_40x200.bin
; Ne pas modifier a la main.
	.text
#define ELF_HEIGHT 35
#define ELF_WIDTH 9
#define OBJ_FIRST 10
; figures : dans datas/lutins.bin (5249 octets), decompresse en $7800
; 0-5 = RUN 1-6, 6 = JUMP 1, vers la gauche : 7 = RUN 1, 8 = JUMP 2, 9 = JUMP 3, puis les objets : 10 = cadeau_vert, 11 = cadeau_rouge, 12 = traineau
ElfFrameLo
	.byt <$7800,<$793B,<$7A76,<$7BB1,<$7CEC,<$7E27,<$7F62,<$809D,<$81D8,<$8313,<$844E,<$8516,<$85E6
ElfFrameHi
	.byt >$7800,>$793B,>$7A76,>$7BB1,>$7CEC,>$7E27,>$7F62,>$809D,>$81D8,>$8313,>$844E,>$8516,>$85E6
ElfFrameW
	.byt 9,9,9,9,9,9,9,9,9,9,8,8,19
ElfFrameH
	.byt 35,35,35,35,35,35,35,35,35,35,25,26,89
