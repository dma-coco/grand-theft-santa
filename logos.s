	.text
;
; Logos de l'ouverture (donnees : datas\logos.s + l'intro _IntroData, tools\gen_logos.py)
;
;   logo <n> <colonne> <ligne> <masque> : dessine le logo ; masque = 0 : opaque (tout le
;                                rectangle), 1 : seules les cases du premier attribut au dernier
;                                octet non vide de chaque ligne sont ecrites, le decor reste autour ;
;   logo_cache <n>              : remet le decor, recopie depuis la copie de l'image.
;
; Un logo est converti pour un debut de ligne blanc sur noir. A chaque ligne, la demo note les
; couleurs (encre, papier) que le decor avait juste apres le rectangle du logo, dessine la ligne,
; puis, si les couleurs ont change, pose les attributs qui les remettent dans les premieres cases
; vides de la fin du logo (ou juste apres) : le reste de la ligne garde ses couleurs.
; La neige passe derriere les logos affiches.
;

; Exemple : la ligne du decor est "papier bleu, encre jaune, pixels...". Le logo, dessine
; par-dessus, remet blanc sur noir a son debut. Sans correction, tout ce qui suit le logo sur la
; ligne deviendrait blanc sur noir ; on pose donc "papier bleu" et "encre jaune" juste apres.
;
; Par logo (8 au plus, indexes par leur numero) :
lg_vis		.byt 0,0,0,0,0,0,0,0	; logo a l'ecran ?
lg_col		.byt 0,0,0,0,0,0,0,0	; colonne d'octet du bord gauche
lg_row		.byt 0,0,0,0,0,0,0,0	; ligne du haut
; Pour le logo en cours de dessin :
lg_n		.byt 0			; son numero
lg_w		.byt 0			; largeur en octets
lg_h		.byt 0			; lignes restant a dessiner
lg_y		.byt 0			; ligne d'ecran en cours
lg_k		.byt 0			; 1re case vide de la fin de la ligne du logo
lg_a		.byt 0			; cases ecrites : [lg_a, lg_e)
lg_e		.byt 0
lg_mask		.byt 0			; 1 = dessin avec masque
lg_p		.byt 0			; case ou poser le prochain attribut de correction
lt_ink		.byt 0			; couleurs du decor apres le logo
lt_paper	.byt 0
sc_ink		.byt 0			; ScanState
sc_paper	.byt 0
ss_n		.byt 0


; ScanState : couleurs en vigueur apres les A premieres cases de la ligne (ss_rd = debut de ligne)
; On rejoue les attributs comme le fait le circuit video : depart blanc (7) sur noir (0), chaque
; attribut d'encre (0-7) ou de papier (16-23) rencontre remplace la couleur correspondante.
ScanState
	sta ss_n
	lda #7
	sta sc_ink
	lda #0
	sta sc_paper
	ldy #0
	cpy ss_n
	beq sst_rts
sst_loop
ss_rd
	lda $1234,y
	tax
	and #$40
	bne sst_next			; pixels
	txa
	and #$18
	beq sst_ink
	cmp #$10
	bne sst_next
	txa
	and #7
	sta sc_paper
	jmp sst_next
sst_ink
	txa
	and #7
	sta sc_ink
sst_next
	iny
	cpy ss_n
	bne sst_loop
sst_rts
	rts


;
; logo <n> <colonne> <ligne> <masque> (parametres lus dans le script, appele par Fetch)
; Pour chaque ligne du logo :
;   1. ScanState : couleurs du decor juste apres le rectangle (avant de l'ecraser)
;   2. cherche la derniere case non vide (lg_k) et, avec le masque, la premiere (lg_a)
;   3. copie les cases [lg_a, lg_e) du logo a l'ecran
;   4. ScanState de nouveau : si les couleurs apres le logo ont change, LogoAttr pose
;      papier puis encre d'origine dans les cases qui suivent lg_k
;
LogoShow
	jsr GetByte
	sta lg_n
	tax
	jsr GetByte
	sta lg_col,x
	jsr GetByte
	sta lg_row,x
	sta lg_y
	jsr GetByte
	sta lg_mask
	ldx lg_n
	lda #1
	sta lg_vis,x
	lda LogoW,x
	sta lg_w
	lda LogoH,x
	sta lg_h
	lda LogoDataLo,x		; dessin du logo (dans l'intro decompressee en $7800),
	sta ls_src+1			; lu par trois boucles : copie, fin et debut de ligne
	sta lk_src+1
	sta la_src+1
	lda LogoDataHi,x
	sta ls_src+2
	sta lk_src+2
	sta la_src+2
	jsr Hide			; neige effacee pendant le dessin
ls_line
	ldx lg_n
	ldy lg_y			; debut de la ligne a l'ecran
	lda SnowLineLo,y
	sta ss_rd+1
	sta ls_dst+1
	sta la_dst+1
	lda SnowLineHi,y
	sta ss_rd+2
	sta ls_dst+2
	sta la_dst+2
	lda lg_col,x			; couleurs du decor apres le rectangle
	clc
	adc lg_w
	jsr ScanState
	lda sc_ink
	sta lt_ink
	lda sc_paper
	sta lt_paper
	ldx lg_n			; la ligne du logo
	lda ls_dst+1
	clc
	adc lg_col,x
	sta ls_dst+1
	bcc ls_dst_ok
	inc ls_dst+2
ls_dst_ok
	ldy lg_w			; premiere case vide de la fin du logo
lk_loop
	dey
	bmi lk_done
lk_src
	lda $1234,y
	cmp #$40
	beq lk_loop
lk_done
	iny
	sty lg_k
	lda #0				; cases a ecrire : tout le rectangle...
	sta lg_a
	lda lg_w
	sta lg_e
	lda lg_mask
	beq lc_copy
	lda lg_k			; ...ou, avec le masque, de la premiere a la derniere non vide
	sta lg_e
	beq lc_done			; ligne vide
	ldy #0
la_loop
la_src
	lda $1234,y
	cmp #$40
	bne la_found
	iny
	bne la_loop
la_found
	sty lg_a
lc_copy
	ldy lg_e
ls_byte
	dey
ls_src
	lda $1234,y
ls_dst
	sta $1234,y
	cpy lg_a
	bne ls_byte
lc_done
	ldx lg_n			; couleurs a la fin du logo
	lda lg_col,x
	clc
	adc lg_w
	jsr ScanState
	ldx lg_n
	lda lg_col,x
	clc
	adc lg_k
	sta lg_p
	lda sc_paper			; papier d'abord (une case d'attribut montre le papier)
	cmp lt_paper
	beq la_ink
	lda lt_paper
	ora #$10
	jsr LogoAttr
la_ink
	lda sc_ink
	cmp lt_ink
	beq ls_next
	lda lt_ink
	jsr LogoAttr
ls_next
	clc				; ligne suivante du logo
	lda ls_src+1
	adc lg_w
	sta ls_src+1
	sta lk_src+1
	sta la_src+1
	bcc ls_src_ok
	inc ls_src+2
	inc lk_src+2
	inc la_src+2
ls_src_ok
	inc lg_y
	dec lg_h
	beq ls_end
	jmp ls_line
ls_end
	jsr LogoSnowRect
	jmp Show

; ecrit l'attribut A dans la case lg_p de la ligne (si elle est dans l'ecran), puis case suivante
LogoAttr
	ldy lg_p
	cpy #40
	bcs lat_rts
la_dst
	sta $1234,y
	inc lg_p
lat_rts
	rts


;
; logo_cache <n> : recopie le decor depuis la copie de l'image (rectangle + 2 cases d'attributs)
; L'ecran ($A000) et la copie ($7800) ont la meme organisation : meme decalage dans les deux,
; seul l'octet de poids fort de l'adresse differe ($28 de moins dans la copie).
; Il faut donc que la copie contienne encore le decor a cet endroit : gen_script.py le verifie
; (les lettres et logos decompresses n'occupent que le haut de la copie, d'ou la ligne mini).
;
LogoHide
	jsr GetByte
	tax
	lda #0
	sta lg_vis,x
	lda lg_row,x
	sta lg_y
	lda LogoH,x
	sta lg_h
	lda LogoW,x
	clc
	adc #2
	adc lg_col,x
	cmp #41
	bcc lh_w_ok
	lda #40
lh_w_ok
	sec
	sbc lg_col,x
	sta lg_w
	lda lg_col,x
	sta lg_k
	jsr Hide
lh_line
	ldy lg_y
	lda SnowLineLo,y
	clc
	adc lg_k
	sta lh_dst+1
	sta lh_src+1
	lda SnowLineHi,y
	adc #0
	sta lh_dst+2
	sec
	sbc #>($A000-IMAGE_BUF)	; meme endroit dans la copie de l image (ecran en $A000)
	sta lh_src+2
	ldy lg_w
	dey
lh_byte
lh_src
	lda $1234,y
lh_dst
	sta $1234,y
	dey
	bpl lh_byte
	inc lg_y
	dec lg_h
	bne lh_line
	jsr LogoSnowRect
	jmp Show


; la neige passe derriere le rectangle qui englobe les logos affiches
LogoSnowRect
	lda #255
	sta _SnowHideTop
	sta _SnowHideBottom
	sta lg_p			; colonne mini
	lda #0
	sta lg_k			; colonne maxi
	ldx #LOGO_COUNT-1
lsr_loop
	lda lg_vis,x
	beq lsr_next
	lda lg_row,x			; haut : la plus petite ligne - 1
	sec
	sbc #1
	cmp _SnowHideTop
	bcs lsr_top
	sta _SnowHideTop
lsr_top
	lda lg_row,x			; bas : la plus grande ligne de fin
	clc
	adc LogoH,x
	ldy _SnowHideBottom
	cpy #255
	beq lsr_bot
	cmp _SnowHideBottom
	bcc lsr_bot_ok
lsr_bot
	sta _SnowHideBottom
lsr_bot_ok
	lda lg_col,x
	cmp lg_p
	bcs lsr_left
	sta lg_p
lsr_left
	lda lg_col,x
	clc
	adc LogoW,x
	adc #1
	cmp lg_k
	bcc lsr_next
	sta lg_k
lsr_next
	dex
	bpl lsr_loop
	lda lg_p
	sta _SnowHideCol
	lda lg_k
	sta _SnowHideColEnd
	rts

; l'ecran est redessine en entier (afficher, cls) : les logos sont oublies
LogoForget
	ldx #LOGO_COUNT-1
	lda #0
lf_loop
	sta lg_vis,x
	dex
	bpl lf_loop
	jmp LogoSnowRect
