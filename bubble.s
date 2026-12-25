	.text
;
; Bulles de texte (donnees : datas\bubbles.s, generees par tools\gen_bubbles.py depuis demo.txt)
;
; Une bulle se dessine en caracteres de 6 x 8 pixels (un octet de large) :
;   - le cadre avec 9 caracteres (BubbleTiles) : 4 coins, 4 cotes, et la pointe placee sous
;     le bord du bas (en miroir pour viser a droite) ;
;   - l'interieur est vide (noir) ; le texte s'y ecrit caractere par caractere (BubbleType),
;     avec la police du jeu de caracteres de l'ecran ($9800 + code * 8, voir FontInit).
; Donnees d'une bulle : colonne, ligne, largeur, hauteur (du texte, en caracteres), colonne de la
; pointe (255 = sans), pointe a droite (0/1), 1re ligne de texte, puis pour chaque ligne :
; decalage, numeros de caracteres, $FF ; $FE a la fin.
;
;
; BubbleOpen sauve le decor sous la bulle (pointe comprise) puis dessine le cadre ; BubbleClose
; remet le decor. La neige passe derriere le cadre pendant ce temps. La sauvegarde remplit
; $9C00-$9FFF (jeu de caracteres alternatif, inutilise) ligne par ligne, puis continue dans
; BubbleSave2 (verifie par tools\gen_bubbles.py).
;

#define BUBBLE_SAVE	$9C00		; 1024 octets (jusqu a $9FFF)
#define BUBBLE_SAVE_END	$A000
#define CHARSET		$9800		; jeu de caracteres standard de l ecran HIRES
#define TILE_EMPTY	0
#define TILE_TL		1
#define TILE_T		2
#define TILE_TR		3
#define TILE_L		4
#define TILE_R		5
#define TILE_BL		6
#define TILE_B		7
#define TILE_BR		8
#define TILE_TAIL	9		; 10 = pointe en miroir

; Deroulement d'une bulle (commande "bulle", r_bubble dans engine.s) :
;   BubbleOpen  -> cadre dessine, decor sauve
;   BubbleType  -> un caractere toutes les 3 images, jusqu'a _BubbleDone = 1
;   (temps de lecture compte par engine.s)
;   BubbleClose -> decor remis

_BubbleDone	.byt 0			; 1 quand tout le texte de la bulle est ecrit
bb_col		.byt 0			; bulle ouverte : position et taille
bb_row		.byt 0			; (colonne d'octet et ligne de pixels du coin haut gauche)
bb_w		.byt 0			; largeur du cadre (texte + 2), en colonnes
bb_h		.byt 0			; hauteur du cadre (texte + 2), en caracteres
bb_tail		.byt 0			; colonne de la pointe (255 = pas de pointe)
bb_tail_r	.byt 0			; 1 = pointe en miroir (vise a droite)
bb_rows		.byt 0			; lignes de pixels sauvegardees
bb_line		.byt 0			; ligne d'ecran en cours (sauvegarde / restauration)
bb_count	.byt 0			; lignes restantes
bb_r		.byt 0			; dessin du cadre : caractere courant
bb_c		.byt 0
cur_col		.byt 0			; ecriture du texte : position du prochain caractere
cur_row		.byt 0
dc_col		.byt 0			; DrawCell : colonne d'octet...
dc_row		.byt 0			; ...et ligne du haut du caractere
dc_transp	.byt 0			; 1 = les lignes vides laissent voir le decor
dc_k		.byt 0			; compteur (ligne du caractere, ou caractere dans FontInit)
bb_ptr		.byt 0,0		; sauvegarde du decor : ligne courante
; suite de la sauvegarde : BUBBLE_SAVE2 ($9400-$96DF, main.s), a la fin de la copie de l'image
; (SAVE2_SIZE dans
; gen_bubbles.py). Libre quand la copie contient les figures du Pere et de la Mere Noel
; (jusqu'a $8ACA), les lutins ou l'intro ; tools\gen_script.py verifie qu'une bulle n'abime pas
; une image dont le script a encore besoin.
#define BubbleSave2	BUBBLE_SAVE2


;
; FontInit : la police des bulles et du texte defilant, dans le jeu de caracteres de l'ecran.
; Caracteres 32 a 127 : ceux de la ROM ($FC78) passes en gras (chaque trait est double vers la
; gauche si la colonne de gauche du caractere est libre, sinon vers la droite).
; FontSelect (A = numero de police de datas\fonts.s, 255 = celle de la ROM) refait la police de
; la ROM puis pose les caracteres de la police choisie par-dessus.
; Un caractere = 8 octets (une ligne de 6 pixels par octet, bits 5..0) ; le caractere de code c
; est en CHARSET + c * 8. Le texte defilant (lignes de texte du bas) et les bulles (dessinees en
; HIRES par DrawCell) lisent tous deux cette meme table : une seule police pour les deux.
;
FontSelect
	sta fs_font
	jsr FontInit
	ldx fs_font
	cpx #255
	beq fs_rts
	lda _FontLo,x			; source
	sta fs_src+1
	lda _FontHi,x
	sta fs_src+2
	lda _FontFirst,x		; destination : CHARSET + premier * 8
	sta fs_dst+1
	lda #0
	sta fs_dst+2
	asl fs_dst+1			; (3 decalages 16 bits = multiplication par 8)
	rol fs_dst+2
	asl fs_dst+1
	rol fs_dst+2
	asl fs_dst+1
	rol fs_dst+2
	lda fs_dst+2
	clc
	adc #>CHARSET
	sta fs_dst+2
	lda _FontCount,x		; octets = nombre * 8
	sta fs_n
fs_char
	ldy #7
fs_byte
fs_src
	lda $1234,y
fs_dst
	sta $1234,y
	dey
	bpl fs_byte
	clc
	lda fs_src+1
	adc #8
	sta fs_src+1
	bcc fs_s_ok
	inc fs_src+2
fs_s_ok
	clc
	lda fs_dst+1
	adc #8
	sta fs_dst+1
	bcc fs_d_ok
	inc fs_dst+2
fs_d_ok
	dec fs_n
	bne fs_char
fs_rts
	rts
fs_font	.byt 255
fs_n	.byt 0

; Copie les 96 caracteres de la ROM ($FC78) vers CHARSET+32*8 en les passant en gras.
; fi_s1 et fi_s2 lisent la meme source : la 1re boucle teste la colonne de gauche (bit 5),
; la 2e ecrit chaque ligne OR elle-meme decalee d'un pixel.
FontInit
	lda #<$FC78
	sta fi_s1+1
	sta fi_s2+1
	lda #>$FC78
	sta fi_s1+2
	sta fi_s2+2
	lda #<(CHARSET+32*8)
	sta fi_d+1
	lda #>(CHARSET+32*8)
	sta fi_d+2
	lda #96
	sta dc_k
fi_glyph
	ldy #7				; la colonne de gauche est-elle utilisee ?
	lda #0
fi_or
fi_s1
	ora $1234,y
	dey
	bpl fi_or
	and #$20
	sta dc_transp
	ldy #7
fi_byte
fi_s2
	lda $1234,y
	and #$3F
	sta dc_col
	ldx dc_transp
	bne fi_right
	asl				; vers la gauche
	jmp fi_mix
fi_right
	lsr				; vers la droite
fi_mix
	ora dc_col
	and #$3F
fi_d
	sta $1234,y
	dey
	bpl fi_byte
	clc				; caractere suivant
	lda fi_s1+1
	adc #8
	sta fi_s1+1
	sta fi_s2+1
	bcc fi_src_ok
	inc fi_s1+2
	inc fi_s2+2
fi_src_ok
	clc
	lda fi_d+1
	adc #8
	sta fi_d+1
	bcc fi_dst_ok
	inc fi_d+2
fi_dst_ok
	dec dc_k
	bne fi_glyph
	rts


; avant chaque ligne sauvee : si elle ne tient plus avant $A000, on passe a BubbleSave2 ;
; puis l'adresse va dans les deux boucles (sauvegarde et restauration)
SavePtr
	lda bb_ptr+1
	cmp #>BUBBLE_SAVE_END-1
	bne sp_set
	lda bb_ptr
	clc
	adc bb_w
	bcc sp_set
	beq sp_set			; finit pile en $9FFF
	lda #<BubbleSave2
	sta bb_ptr
	lda #>BubbleSave2
	sta bb_ptr+1
sp_set
	lda bb_ptr
	sta bs_save+1
	sta bc_save+1
	lda bb_ptr+1
	sta bs_save+2
	sta bc_save+2
	rts

; apres chaque ligne : bb_ptr += largeur
NextPtr
	clc
	lda bb_ptr
	adc bb_w
	sta bb_ptr
	bcc np_rts
	inc bb_ptr+1
np_rts
	rts


; octet suivant des donnees de la bulle dans A
BubbleByte
bb_rd
	lda $1234
	inc bb_rd+1
	bne bbb_ok
	inc bb_rd+2
bbb_ok
	rts


;
; void BubbleOpen(char n)
;   1. lit l'en-tete de la bulle n (position, taille, pointe, debut du texte)
;   2. indique a la neige la zone a eviter (_SnowHide...)
;   3. sauve le decor sous le cadre et la pointe
;   4. dessine le cadre caractere par caractere, puis la pointe
; Les donnees restent pointees par bb_rd : BubbleType continue la lecture la ou on s'arrete.
;
_BubbleOpen
	ldy #0
	lda (sp),y
	tax
	lda BubbleDataLo,x
	sta bb_rd+1
	lda BubbleDataHi,x
	sta bb_rd+2
	lda #0
	sta _BubbleDone

	jsr BubbleByte			; en-tete
	sta bb_col
	sta _SnowHideCol
	jsr BubbleByte
	sta bb_row
	jsr BubbleByte
	clc
	adc #2
	sta bb_w
	clc
	adc bb_col
	sec
	sbc #1
	sta _SnowHideColEnd
	jsr BubbleByte
	clc
	adc #2
	sta bb_h
	asl				; lignes de pixels du cadre = hauteur * 8
	asl
	asl
	sta bb_rows
	jsr BubbleByte
	sta bb_tail
	jsr BubbleByte
	sta bb_tail_r
	jsr BubbleByte			; 1re ligne du texte (centrage vertical)
	clc
	adc #1
	asl
	asl
	asl
	clc
	adc bb_row
	sta cur_row
	jsr BubbleByte			; decalage de la 1re ligne
	sec				; (colonne du texte = colonne + 1 + decalage)
	adc bb_col
	sta cur_col

	lda bb_row			; la neige passe derriere le cadre (pas la pointe)
	sec
	sbc #1
	sta _SnowHideTop
	lda bb_row
	clc
	adc bb_rows
	sta _SnowHideBottom

	lda bb_tail			; pointe : 8 lignes de plus a sauvegarder
	cmp #255
	beq bo_no_tail
	lda bb_rows
	clc
	adc #8
	sta bb_rows
bo_no_tail

	; --- sauvegarde du decor ---
	lda #<BUBBLE_SAVE
	sta bb_ptr
	lda #>BUBBLE_SAVE
	sta bb_ptr+1
	lda bb_row
	sta bb_line
	lda bb_rows
	sta bb_count
bs_line
	jsr SavePtr
	ldy bb_line
	lda SnowLineLo,y
	clc
	adc bb_col
	sta bs_scr+1
	lda SnowLineHi,y
	adc #0
	sta bs_scr+2
	ldx #0
bs_byte
bs_scr
	lda $1234,x
bs_save
	sta $1234,x
	inx
	cpx bb_w
	bne bs_byte
	jsr NextPtr
	inc bb_line
	dec bb_count
	bne bs_line

	; --- cadre : coins et cotes autour, interieur vide ---
	lda #0
	sta dc_transp
	sta bb_r
bd_row
	lda #0
	sta bb_c
bd_cell
	ldx #TILE_TL			; colonne de la grille : gauche / milieu / droite...
	lda bb_c
	beq bd_tile
	inx
	clc
	adc #1
	cmp bb_w
	bne bd_tile
	inx
bd_tile
	lda bb_r			; ...puis ligne : haut / milieu / bas
	beq bd_tile_ok
	clc
	adc #1
	cmp bb_h
	beq bd_bottom
	txa				; milieu : gauche, vide, droite
	cmp #TILE_TL
	beq bd_left
	cmp #TILE_TR
	beq bd_right
	ldx #TILE_EMPTY
	jmp bd_tile_ok
bd_left
	ldx #TILE_L
	jmp bd_tile_ok
bd_right
	ldx #TILE_R
	jmp bd_tile_ok
bd_bottom
	txa				; bas : haut-gauche/haut/haut-droite -> bas-gauche/bas/bas-droite
	clc
	adc #TILE_BL-TILE_TL
	tax
bd_tile_ok
	txa
	jsr TileAddr
	lda bb_col
	clc
	adc bb_c
	sta dc_col
	lda bb_r
	asl
	asl
	asl
	clc
	adc bb_row
	sta dc_row
	jsr DrawCell
	inc bb_c
	lda bb_c
	cmp bb_w
	bne bd_cell
	inc bb_r
	lda bb_r
	cmp bb_h
	bne bd_row

	; --- pointe sous le bord du bas (transparente : le decor reste autour) ---
	lda bb_tail
	cmp #255
	beq bo_done
	sta dc_col
	lda bb_h
	asl
	asl
	asl
	clc
	adc bb_row
	sta dc_row
	lda #TILE_TAIL
	clc
	adc bb_tail_r
	jsr TileAddr
	lda #1
	sta dc_transp
	jsr DrawCell
bo_done
	rts


; A = numero de caractere du cadre -> adresse de son dessin dans dc_src
TileAddr
	asl
	asl
	asl
	clc
	adc #<BubbleTiles
	sta dc_src+1
	lda #>BubbleTiles
	adc #0
	sta dc_src+2
	rts


; dessine 8 octets (dc_src) en colonne dc_col, lignes dc_row..dc_row+7 (bit 6 force : octet de dessin)
; dc_transp = 1 : une ligne vide ($40) laisse le decor
DrawCell
	lda #0
	sta dc_k
dc_line
	lda dc_row
	clc
	adc dc_k
	tay
	lda SnowLineLo,y
	clc
	adc dc_col
	sta dc_dst+1
	lda SnowLineHi,y
	adc #0
	sta dc_dst+2
	ldx dc_k
dc_src
	lda $1234,x
	ora #$40
	ldy dc_transp
	beq dc_dst
	cmp #$40
	beq dc_next
dc_dst
	sta $1234
dc_next
	inc dc_k
	lda dc_k
	cmp #8
	bne dc_line
	rts


;
; void BubbleType(void) : ecrit le caractere suivant de la bulle ouverte
;
_BubbleType
	lda _BubbleDone
	bne bt_rts
bt_read
	jsr BubbleByte
	cmp #$FE			; fin du texte
	beq bt_end
	cmp #$FF			; fin de ligne : ligne suivante, avec son decalage
	bne bt_char
	jsr BubbleByte			; decalage de la ligne suivante, ou $FE : fin du texte
	cmp #$FE
	beq bt_end
	sec
	adc bb_col
	sta cur_col
	lda cur_row
	clc
	adc #8
	sta cur_row
	jmp bt_read
bt_char
	ldx #0				; dessin du caractere : CHARSET + code * 8
	stx dc_src+2
	asl
	rol dc_src+2
	asl
	rol dc_src+2
	asl
	rol dc_src+2
	sta dc_src+1
	lda dc_src+2
	adc #>CHARSET			; (retenue a 0 : code < 128)
	sta dc_src+2
	lda cur_col
	sta dc_col
	lda cur_row
	sta dc_row
	lda #0
	sta dc_transp
	jsr DrawCell
	inc cur_col
bt_rts
	rts
bt_end
	lda #1
	sta _BubbleDone
	rts


;
; void BubbleClose(void) : remet le decor sous la bulle
;
_BubbleClose
	lda #255			; la neige redevient visible partout
	sta _SnowHideTop
	sta _SnowHideBottom
	lda #<BUBBLE_SAVE
	sta bb_ptr
	lda #>BUBBLE_SAVE
	sta bb_ptr+1
	lda bb_row
	sta bb_line
	lda bb_rows
	sta bb_count
bc_line
	jsr SavePtr
	ldy bb_line
	lda SnowLineLo,y
	clc
	adc bb_col
	sta bc_scr+1
	lda SnowLineHi,y
	adc #0
	sta bc_scr+2
	ldx #0
bc_byte
bc_save
	lda $1234,x
bc_scr
	sta $1234,x
	inx
	cpx bb_w
	bne bc_byte
	jsr NextPtr
	inc bb_line
	dec bb_count
	bne bc_line
	rts
