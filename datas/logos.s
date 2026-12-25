; Fichier genere par tools/gen_logos.py - ne pas modifier a la main
	.text
#define LOGO_COUNT 2
; logos : 0 grand_theft 31x52, 1 santa 24x51
; dessins : dans datas/logos.bin (2836 octets), apres les lettres dans l'intro ($7BE9)
LogoW	.byt 31,24
LogoH	.byt 52,51
LogoDataLo	.byt <$7BE9,<$8235
LogoDataHi	.byt >$7BE9,>$8235
