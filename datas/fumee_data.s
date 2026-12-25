; Fichier genere par tools/gen_fond_mere.py depuis images bin/FOND_MERE_ZA_O0_L0_40X200_SPRITE.bin
; Fumee : EOR entre les deux figures. Ne pas modifier a la main.
	.text
#define SMOKE_TOP 28
#define SMOKE_COL 9
#define SMOKE_HEIGHT 32
SmokeMid		; colonne du milieu
	.byt $04,$00,$00,$00,$08,$06,$06,$00,$00,$00,$38,$20,$38,$35,$34,$3C,$1F,$0F,$0D,$0F,$2D,$0C,$0C,$00,$1D,$1E,$18,$30,$3C,$32,$12,$1C
SmokeSides		; bits 0-2 : colonne de gauche, bits 3-5 : colonne de droite
	.byt $00,$00,$00,$00,$00,$00,$28,$10,$00,$02,$06,$02,$01,$00,$21,$00,$20,$30,$30,$31,$33,$31,$20,$20,$01,$01,$00,$00,$00,$00,$00,$00
