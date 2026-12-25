	.text
;
; Sprite du Pere Noel (donnees : datas\santa.s, genere par tools\gen_santa.py)
; et fonte des lettres.
;
; Le sprite est pose les pieds en bas de l'ecran. Avant de le dessiner, on sauvegarde le decor
; qu'il recouvre dans SANTA_SAVE ; SantaErase le remet. Un octet $40 du sprite est transparent :
; on garde le decor s'il s'agit de pixels (un attribut du decor casserait les couleurs du sprite).
;
; Une figure (frame) = un rectangle de SantaWidth[frame] octets x SANTA_HEIGHT lignes, plus une
; table de longueurs SantaLen (une par ligne) : au-dela de cette longueur, la ligne du sprite
; n'a plus rien a dessiner et le decor est garde tel quel (gain de temps et pas de "trou").
; Les figures sont dans la copie de l'image (IMAGE_BUF), decompressees par EnsureSanta (engine.s).
;
; Cycle d'utilisation par engine.s : SantaErase (remet le decor) puis SantaDraw (sauve le decor
; a la nouvelle place et dessine) ; la neige est effacee avant et redessinee apres (Hide / Show).
;

#define SANTA_TOP	(GROUND_Y-SANTA_HEIGHT)	; les pieds sur le sol enneige
; SANTA_SAVE (main.s) : decor sauvegarde, SANTA_MAX_WIDTH x SANTA_HEIGHT octets, a la place de
; fond_solo compresse (qui ne sert plus apres le premier "charger fond_solo")
#define MELT_BOTTOM	197		; derniere ligne qui fond (le sol commence en 198)

_SantaVisible	.byt 0			; 1 = le Pere Noel est a l'ecran (le decor est sauvegarde)
_SantaCol	.byt 0			; colonne d'octet de son bord gauche
santa_w		.byt 0			; largeur en octets de la figure affichee
santa_src	.byt 0,0		; adresse de la figure affichee
santa_line	.byt 0			; ligne d'ecran en cours
santa_count	.byt 0			; lignes restantes
santa_bg	.byt 0			; octet du decor sous l'octet du sprite en cours
santa_rowlen	.byt 0			; longueur utile de la ligne : au-dela, on garde le decor
santa_len	.byt 0,0		; table des longueurs de la figure affichee

mc_col		.byt 0			; fonte : colonne d'octet qui descend
mc_top		.byt 0			; ligne du haut de la partie qui descend
mc_off		.byt 0			; colonne dans le sprite, puis decalage dans la sauvegarde
santa_bot	.byt 0,0		; decalage de la ligne MELT_BOTTOM dans le sprite / la sauvegarde
mc_v		.byt 0
mc_coff		.byt 0			; colonne dans le sprite


;
; void SantaDraw(char frame, char col)
;   1. lit la largeur, l'adresse et la table de longueurs de la figure frame
;   2. pour chaque ligne : sauve le decor dans SANTA_SAVE, puis ecrit les octets du sprite
;      (sauf les transparents $40 poses sur des pixels du decor)
;   3. calcule santa_bot, utile a la fonte des lettres derriere le Pere Noel
;
_SantaDraw
	ldy #0
	lda (sp),y			; frame
	tax
	lda SantaWidth,x
	sta santa_w
	lda SantaDataLo,x
	sta santa_src
	sta sd_src+1
	lda SantaDataHi,x
	sta santa_src+1
	sta sd_src+2
	lda SantaLenLo,x
	sta santa_len
	sta sd_len+1
	sta mb_len+1
	lda SantaLenHi,x
	sta santa_len+1
	sta sd_len+2
	sta mb_len+2
	ldy #2
	lda (sp),y			; col
	sta _SantaCol
	lda #<SANTA_SAVE		; la sauvegarde se remplit depuis son debut
	sta sd_save+1
	lda #>SANTA_SAVE
	sta sd_save+2
	lda #SANTA_TOP
	sta santa_line
	lda #SANTA_HEIGHT
	sta santa_count

sd_line
	ldy santa_line
	lda SnowLineLo,y
	clc
	adc _SantaCol
	sta sd_scr_r+1
	sta sd_scr_w+1
	lda SnowLineHi,y
	adc #0
	sta sd_scr_r+2
	sta sd_scr_w+2
	lda santa_line			; longueur utile de cette ligne
	sec
	sbc #SANTA_TOP
	tax
sd_len
	lda $1234,x
	sta santa_rowlen
	ldx #0
sd_byte
sd_scr_r
	lda $1234,x
sd_save
	sta $1234,x			; sauvegarde du decor
	sta santa_bg
	cpx santa_rowlen
	bcs sd_next			; au-dela de la ligne utile : decor intact
sd_src
	lda $1234,x
	cmp #$40
	bne sd_put			; octet opaque du sprite
	bit santa_bg			; transparent : on garde le decor si ce sont des pixels
	bvs sd_next
sd_put
sd_scr_w
	sta $1234,x
sd_next
	inx
	cpx santa_w
	bne sd_byte

	clc				; ligne suivante : source et sauvegarde avancent de santa_w
	lda sd_src+1
	adc santa_w
	sta sd_src+1
	bcc sd_src_ok
	inc sd_src+2
sd_src_ok
	clc
	lda sd_save+1
	adc santa_w
	sta sd_save+1
	bcc sd_save_ok
	inc sd_save+2
sd_save_ok
	inc santa_line
	dec santa_count
	bne sd_line

	lda #0			; santa_bot = santa_w * (MELT_BOTTOM - SANTA_TOP), pour la fonte
	sta santa_bot
	sta santa_bot+1
	ldx #MELT_BOTTOM-SANTA_TOP
sd_mul
	clc
	lda santa_bot
	adc santa_w
	sta santa_bot
	bcc sd_mul_ok
	inc santa_bot+1
sd_mul_ok
	dex
	bne sd_mul

	lda #1
	sta _SantaVisible
	rts


;
; void SantaErase(void) : remet le decor sauvegarde
; (recopie SANTA_SAVE ligne par ligne a l'emplacement du sprite ; sans effet s'il n'est pas affiche)
;
_SantaErase
	lda _SantaVisible
	bne se_go
	rts				; pas affiche : rien a effacer
se_go
	lda #<SANTA_SAVE
	sta se_save+1
	lda #>SANTA_SAVE
	sta se_save+2
	lda #SANTA_TOP
	sta santa_line
	lda #SANTA_HEIGHT
	sta santa_count
se_line
	ldy santa_line
	lda SnowLineLo,y
	clc
	adc _SantaCol
	sta se_scr+1
	lda SnowLineHi,y
	adc #0
	sta se_scr+2
	ldx #0
se_byte
se_save
	lda $1234,x
se_scr
	sta $1234,x
	inx
	cpx santa_w
	bne se_byte
	clc
	lda se_save+1
	adc santa_w
	sta se_save+1
	bcc se_save_ok
	inc se_save+2
se_save_ok
	inc santa_line
	dec santa_count
	bne se_line
	lda #0
	sta _SantaVisible
	rts


;
; void MeltColumn(char col, char top)
; Fait descendre d'une ligne la colonne d'octets col, entre les lignes top et MELT_BOTTOM
; (la ligne du bas disparait dans le sol, la ligne top devient vide).
; Si la colonne est sous le Pere Noel, on fait fondre le decor sauvegarde et on recompose l'ecran.
;
; Le parcours se fait de bas en haut : chaque ligne recoit la ligne du dessus, comme quand on
; fait glisser une colonne de briques d'un cran vers le bas. engine.s (MeltFrame) appelle cette
; routine 6 fois par image sur des colonnes tirees au hasard : la lettre "coule" irregulierement.
;
_MeltColumn
	ldy #0
	lda (sp),y
	sta mc_col
	ldy #2
	lda (sp),y
	sta mc_top

	lda _SantaVisible		; colonne entre _SantaCol et _SantaCol + santa_w - 1 ?
	beq mc_screen
	lda mc_col
	sec
	sbc _SantaCol
	bcc mc_screen
	cmp santa_w
	bcs mc_screen
	sta mc_off
	jmp mc_buffer

	; --- colonne libre : on decale directement l'ecran ---
mc_screen
	ldy #MELT_BOTTOM
ms_loop
	lda SnowLineLo,y
	clc
	adc mc_col
	sta ms_w+1
	lda SnowLineHi,y
	adc #0
	sta ms_w+2
	lda #$40			; ligne du haut : devient vide
	cpy mc_top
	beq ms_w
	lda SnowLineLo-1,y		; sinon : recoit la ligne du dessus
	clc
	adc mc_col
	sta ms_r+1
	lda SnowLineHi-1,y
	adc #0
	sta ms_r+2
ms_r
	lda $1234
ms_w
	sta $1234
	cpy mc_top
	beq ms_done
	dey
	jmp ms_loop
ms_done
	rts


	; --- colonne sous le Pere Noel : on decale le decor sauvegarde ---
mc_buffer
	sta mc_coff
	clc				; decalage = santa_bot + colonne dans le sprite
	lda santa_bot
	adc mc_off
	sta mc_off
	lda santa_bot+1
	adc #0
	tax
	clc
	lda #<SANTA_SAVE
	adc mc_off
	sta mb_wr+1
	txa
	adc #>SANTA_SAVE
	sta mb_wr+2
	clc
	lda santa_src
	adc mc_off
	sta mb_spr+1
	txa
	adc santa_src+1
	sta mb_spr+2

	ldy #MELT_BOTTOM
mb_loop
	lda SnowLineLo,y		; adresse ecran de la ligne
	clc
	adc mc_col
	sta mb_scr+1
	lda SnowLineHi,y
	adc #0
	sta mb_scr+2
	sec				; octet du dessus dans la sauvegarde
	lda mb_wr+1
	sbc santa_w
	sta mb_rd+1
	lda mb_wr+2
	sbc #0
	sta mb_rd+2

	lda #$40
	cpy mc_top
	beq mb_store
mb_rd
	lda $1234
mb_store
mb_wr
	sta $1234
	sta mc_v
mb_spr
	lda $1234			; recomposition : sprite opaque, sinon decor si ce sont des pixels
	cmp #$40			; ou si on est au-dela de la ligne utile du sprite
	bne mb_scr
	tya
	sec
	sbc #SANTA_TOP
	tax
mb_len
	lda $1234,x
	cmp mc_coff
	bcc mb_bg
	beq mb_bg
	bit mc_v
	bvs mb_bg
	lda #$40
	bne mb_scr
mb_bg
	lda mc_v
mb_scr
	sta $1234

	cpy mc_top
	beq mb_done
	lda mb_rd+1			; ligne precedente
	sta mb_wr+1
	lda mb_rd+2
	sta mb_wr+2
	sec
	lda mb_spr+1
	sbc santa_w
	sta mb_spr+1
	lda mb_spr+2
	sbc #0
	sta mb_spr+2
	dey
	jmp mb_loop
mb_done
	rts


;
; void SnowGroundReset(char first_col, char last_col)
; La neige retombe jusqu'au sol sur ces colonnes d'octets (lettre qui fond).
;
_SnowGroundReset
	ldy #2
	lda (sp),y			; derniere colonne + 1, en pixels
	clc
	adc #1
	jsr sgr_times6
	sta sgr_end+1
	ldy #0
	lda (sp),y
	jsr sgr_times6
	tay
	lda #GROUND_Y
sgr_loop
	sta SnowGround,y
	iny
sgr_end
	cpy #0
	bne sgr_loop
	rts

; A = A * 6 (colonne d'octet -> premier pixel) : A*2 + A*4
sgr_times6
	asl
	sta mc_v
	asl
	clc
	adc mc_v
	rts
