	.text
;
; Fumee de la cigarette de la Mere Noel (tableau 2) : commande fumee <duree> | off
;
; Deux figures en alternance : celle de l'image, et celle de sa copie retouchee ..._SPRITE.bin. Chaque octet
; de l'ecran est inverse (EOR) avec la difference entre les deux (datas\fumee_data.s, genere par
; tools\gen_fond_mere.py) : le meme EOR fait l'aller et le retour. Seuls des pixels changent, jamais
; un attribut : la fumee suit donc le ciel pendant le coucher de soleil.
; Elle vit en arriere-plan, comme le texte defilant : SmokeStep est appele a chaque image.
;
smoke_time	.byt 0			; images par figure (0 : pas de fumee)
smoke_cnt	.byt 0			; images restantes avant l'autre figure

f_smoke					; fumee <images par figure (0 : off)>
	jsr GetByte
	sta smoke_time
	sta smoke_cnt
	rts

SmokeStep
	lda smoke_time
	beq sm_rts
	dec smoke_cnt
	bne sm_rts
	sta smoke_cnt
	ldx #SMOKE_HEIGHT-1
sm_line
	lda SnowLineLo+SMOKE_TOP,x
	sta SUN_PTR			; pointeur en page zero (engine.s)
	lda SnowLineHi+SMOKE_TOP,x
	sta SUN_PTR+1
	ldy #SMOKE_COL
	lda SmokeSides,x		; colonne de gauche
	and #%00000111
	eor (SUN_PTR),y
	sta (SUN_PTR),y
	iny
	lda SmokeMid,x			; colonne du milieu
	eor (SUN_PTR),y
	sta (SUN_PTR),y
	iny
	lda SmokeSides,x		; colonne de droite
	and #%00111000
	eor (SUN_PTR),y
	sta (SUN_PTR),y
	dex
	bpl sm_line
sm_rts
	rts
