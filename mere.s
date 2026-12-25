	.text
;
; Sprite de la Mere Noel (donnees : datas\mere.s, genere par tools\gen_mere.py)
;
; Meme principe que le Pere Noel (santa.s) : decor sauve dans MERE_SAVE avant de dessiner,
; octet $40 transparent. En plus, le sprite est coupe au bord droit de l'ecran (colonne 39) :
; elle peut entrer petit a petit par la droite (col jusqu'a 39).
;

#define MERE_TOP	(GROUND_Y-MERE_HEIGHT)	; les pieds en ligne 197
; MERE_SAVE (main.s, $9300) : decor sauvegarde, 11 x 81 = 891 octets, dans la fin de la copie de
; l'image, juste apres les figures du Pere et de la Mere Noel (qui y sont quand elle est dessinee)

_MereVisible	.byt 0			; 1 = la Mere Noel est a l'ecran (le decor est sauvegarde)
_MereCol	.byt 0			; colonne d'octet de son bord gauche
_mere_w		.byt 0			; largeur affichee (coupee au bord droit)
mere_full_w	.byt 0			; largeur de la figure dans les donnees
mere_line	.byt 0			; ligne d'ecran en cours
mere_count	.byt 0			; lignes restantes
mere_bg		.byt 0			; octet du decor sous l'octet du sprite en cours


;
; void MereDraw(char frame, char col)
;   1. lit la largeur et l'adresse de la figure, calcule la largeur visible (bord droit)
;   2. pour chaque ligne : sauve le decor visible dans MERE_SAVE puis ecrit le sprite
;      (octets $40 transparents sur les pixels du decor)
; La sauvegarde ne contient que la partie visible : MereErase utilise la meme largeur _mere_w.
;
_MereDraw
	ldy #0
	lda (sp),y			; frame
	tax
	lda MereWidth,x
	sta mere_full_w
	lda MereDataLo,x
	sta md_src+1
	lda MereDataHi,x
	sta md_src+2
	ldy #2
	lda (sp),y			; col
	sta _MereCol
	lda #40				; largeur affichee = min(largeur, 40 - col)
	sec
	sbc _MereCol
	cmp mere_full_w
	bcc md_clip
	lda mere_full_w
md_clip
	sta _mere_w
	lda #<MERE_SAVE
	sta md_save+1
	lda #>MERE_SAVE
	sta md_save+2
	lda #MERE_TOP
	sta mere_line
	lda #MERE_HEIGHT
	sta mere_count

md_line
	ldy mere_line
	lda SnowLineLo,y
	clc
	adc _MereCol
	sta md_scr_r+1
	sta md_scr_w+1
	lda SnowLineHi,y
	adc #0
	sta md_scr_r+2
	sta md_scr_w+2
	ldx #0
md_byte
md_scr_r
	lda $1234,x
md_save
	sta $1234,x			; sauvegarde du decor
	sta mere_bg
md_src
	lda $1234,x
	cmp #$40
	bne md_put			; octet opaque du sprite
	bit mere_bg			; transparent : on garde le decor si ce sont des pixels
	bvs md_next
md_put
md_scr_w
	sta $1234,x
md_next
	inx
	cpx _mere_w
	bne md_byte

	clc				; ligne suivante : la source avance de toute la largeur,
	lda md_src+1			; la sauvegarde de la largeur affichee
	adc mere_full_w
	sta md_src+1
	bcc md_src_ok
	inc md_src+2
md_src_ok
	clc
	lda md_save+1
	adc _mere_w
	sta md_save+1
	bcc md_save_ok
	inc md_save+2
md_save_ok
	inc mere_line
	dec mere_count
	bne md_line

	lda #1
	sta _MereVisible
	rts


;
; void MereErase(void) : remet le decor sauvegarde (sans effet si elle n'est pas affichee)
;
_MereErase
	lda _MereVisible
	bne me_go
	rts				; pas affichee : rien a effacer
me_go
	lda #<MERE_SAVE
	sta me_save+1
	lda #>MERE_SAVE
	sta me_save+2
	lda #MERE_TOP
	sta mere_line
	lda #MERE_HEIGHT
	sta mere_count
me_line
	ldy mere_line
	lda SnowLineLo,y
	clc
	adc _MereCol
	sta me_scr+1
	lda SnowLineHi,y
	adc #0
	sta me_scr+2
	ldx #0
me_byte
me_save
	lda $1234,x
me_scr
	sta $1234,x
	inx
	cpx _mere_w
	bne me_byte
	clc
	lda me_save+1
	adc _mere_w
	sta me_save+1
	bcc me_save_ok
	inc me_save+2
me_save_ok
	inc mere_line
	dec mere_count
	bne me_line
	lda #0
	sta _MereVisible
	rts
