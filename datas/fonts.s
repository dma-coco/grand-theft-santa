; Fichier genere par tools/gen_fonts.py a partir du dossier polices\ - ne pas modifier
	.text
; Les polices ne servent qu'une fois, au debut (commande police : FontSelect les copie dans le
; jeu de caracteres). Elles ne prennent donc pas de place dans le programme : ce fichier est le
; dernier d'OSDKFILE avec demarrage.s, et des octets de bourrage le font commencer dans la copie de l'image
; (IMAGE_BUF, $7800), libre au demarrage et ecrasee au premier "charger".
; tools\check_mem.py verifie que le programme finit avant (_FinProgramme).
_FinProgramme
	.dsb IMAGE_BUF-*,0
; polices : 0 gta
_FontLo	.byt <Font_gta
_FontHi	.byt >Font_gta
Font_gta		; polices\gta.s, caracteres 32 a 90
	.byt $00,$00,$00,$00,$00,$00,$00,$00
	.byt $0C,$0C,$0C,$0C,$0C,$00,$0C,$0C
	.byt $12,$12,$12,$00,$00,$00,$00,$00
	.byt $12,$3E,$12,$12,$3E,$12,$00,$00
	.byt $08,$1E,$28,$1C,$0A,$3C,$08,$00
	.byt $22,$24,$08,$10,$22,$00,$00,$00
	.byt $18,$24,$18,$2A,$24,$1A,$00,$00
	.byt $0C,$0C,$08,$00,$00,$00,$00,$00
	.byt $04,$08,$10,$10,$10,$08,$04,$00
	.byt $10,$08,$04,$04,$04,$08,$10,$00
	.byt $00,$12,$0C,$3E,$0C,$12,$00,$00
	.byt $00,$08,$08,$3E,$08,$08,$00,$00
	.byt $00,$00,$00,$00,$00,$0C,$0C,$18
	.byt $00,$00,$00,$3E,$3E,$00,$00,$00
	.byt $00,$00,$00,$00,$00,$0C,$0C,$00
	.byt $02,$04,$08,$10,$20,$00,$00,$00
	.byt $1C,$36,$36,$36,$36,$36,$1C,$00
	.byt $0C,$1C,$3C,$0C,$0C,$0C,$3E,$00
	.byt $3C,$36,$06,$1C,$30,$36,$3E,$00
	.byt $3C,$36,$06,$1C,$06,$36,$3C,$00
	.byt $0E,$1E,$36,$36,$3E,$06,$06,$00
	.byt $3E,$30,$3C,$06,$06,$36,$3C,$00
	.byt $1C,$30,$3C,$36,$36,$36,$1C,$00
	.byt $3E,$36,$06,$0C,$18,$18,$18,$00
	.byt $1C,$36,$36,$1C,$36,$36,$1C,$00
	.byt $1C,$36,$36,$1E,$06,$0C,$38,$00
	.byt $00,$0C,$0C,$00,$0C,$0C,$00,$00
	.byt $00,$0C,$0C,$00,$0C,$0C,$18,$00
	.byt $04,$08,$10,$20,$10,$08,$04,$00
	.byt $00,$00,$3E,$00,$3E,$00,$00,$00
	.byt $10,$08,$04,$02,$04,$08,$10,$00
	.byt $1C,$36,$06,$0C,$0C,$00,$0C,$00
	.byt $1C,$22,$2E,$2A,$2E,$20,$1E,$00
	.byt $1C,$36,$36,$3E,$36,$36,$30,$30
	.byt $3C,$36,$36,$3C,$36,$36,$3C,$00
	.byt $1E,$36,$30,$30,$30,$36,$1E,$00
	.byt $3C,$36,$36,$36,$36,$36,$3C,$00
	.byt $3E,$30,$30,$3C,$30,$30,$3E,$00
	.byt $3E,$30,$30,$3C,$30,$30,$30,$00
	.byt $1E,$36,$30,$3E,$36,$36,$1E,$06
	.byt $36,$36,$36,$3E,$36,$36,$36,$00
	.byt $1E,$0C,$0C,$0C,$0C,$0C,$1E,$00
	.byt $0E,$06,$06,$06,$36,$36,$1C,$00
	.byt $36,$36,$3C,$38,$3C,$36,$36,$00
	.byt $30,$30,$30,$30,$30,$30,$3E,$00
	.byt $36,$3E,$3E,$36,$36,$36,$30,$30
	.byt $36,$3E,$3E,$36,$36,$36,$30,$30
	.byt $1C,$36,$36,$36,$36,$36,$1C,$00
	.byt $3C,$36,$36,$3C,$30,$30,$30,$00
	.byt $1C,$36,$36,$36,$36,$3E,$1E,$06
	.byt $3C,$36,$36,$3C,$36,$36,$36,$06
	.byt $1E,$36,$30,$1C,$06,$36,$1E,$00
	.byt $3E,$3E,$0C,$0C,$0C,$0C,$0C,$00
	.byt $36,$36,$36,$36,$36,$36,$1C,$00
	.byt $36,$36,$36,$36,$36,$1C,$08,$00
	.byt $36,$36,$36,$36,$3E,$3E,$14,$00
	.byt $36,$36,$1C,$08,$1C,$36,$36,$00
	.byt $36,$36,$36,$1C,$0C,$0C,$0C,$00
	.byt $3E,$06,$0C,$18,$30,$30,$3E,$00
_FontFirst	.byt 32
_FontCount	.byt 59
