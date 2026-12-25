	.text
;
; Lettres qui montent du bas de l'ecran (donnees : datas\letters.s, genere par tools\gen_letters.py)
; Un bloc de lettre = LETTER_HEIGHT lignes x 5 octets (attribut couleur, 3 octets de pixels, attribut blanc)
;
; Les dessins des lettres ne sont pas dans le programme : ils font partie de l'intro
; (datas\intro_data.s, compressee), decompressee dans la copie de l'image (IMAGE_BUF, $7800) a la premiere commande "lettre".
; GlyphDataLo/Hi donnent l'adresse de chaque lettre la-dedans, GlyphProfLo/Hi son profil :
; pour chacune des 18 colonnes de pixels, la premiere ligne pleine (255 = colonne vide).
;
; Une lettre qui monte (commande "lettre", r_letter dans engine.s) :
;   chaque image, engine.s remonte la lettre de 1 a 3 lignes et appelle LetterDraw ;
;   arrivee en LETTER_FINAL_Y, LetterLand transforme son profil en "sol" pour la neige,
;   qui s'accumule alors sur le haut de la lettre.
;

#define SCREEN_LINES	200
#define LETTER_FINAL_Y	173		; ligne du haut des lettres une fois posees (bas en 197)
#define GROUND_Y	198		; sol de la neige = juste sous le lettrage (lignes 198-199)
#define GROUND_HEIGHT	2		; epaisseur du sol blanc (commande "sol" du script)

letter_line	.byt 0			; ligne d'ecran en cours de dessin
letter_count	.byt 0			; lignes restant a dessiner / a effacer
ll_tmp		.byt 0			; calcul colonne * 6


;
; void LetterDraw(char glyph, char col, char top, char step)
; Dessine la lettre (colonne d'octet col = attribut de gauche) avec son haut en ligne top,
; puis efface les step lignes qu'elle occupait juste en dessous (elle vient de monter de step).
; Les lignes hors ecran (>= GROUND_Y, sol compris) sont ignorees : la lettre sort du sol.
;
_LetterDraw
	ldy #0
	lda (sp),y			; glyph
	tax
	lda GlyphDataLo,x
	sta ld_src+1
	lda GlyphDataHi,x
	sta ld_src+2
	ldy #2
	lda (sp),y			; col
	sta ld_col+1			; (colonne ecrite dans les deux "adc #" plus bas)
	sta lc_col+1
	ldy #4
	lda (sp),y			; top
	sta letter_line
	lda #LETTER_HEIGHT
	sta letter_count

ld_line_loop
	ldy letter_line
	cpy #GROUND_Y
	bcs ld_next_line		; ligne hors ecran
	lda SnowLineLo,y		; adresse de la ligne (table de snow_tables.s) + colonne
	clc
ld_col
	adc #0
	sta ld_dst+1
	lda SnowLineHi,y
	adc #0
	sta ld_dst+2
	ldx #4
ld_copy
ld_src
	lda $1234,x
ld_dst
	sta $1234,x
	dex
	bpl ld_copy
ld_next_line
	clc				; source : ligne suivante du bloc
	lda ld_src+1
	adc #5
	sta ld_src+1
	bcc ld_src_ok
	inc ld_src+2
ld_src_ok
	inc letter_line
	dec letter_count
	bne ld_line_loop

	; efface les lignes liberees sous la lettre (letter_line = top + LETTER_HEIGHT)
	ldy #6
	lda (sp),y			; step
	beq ld_done
	sta letter_count
lc_line_loop
	ldy letter_line
	cpy #GROUND_Y
	bcs ld_done
	lda SnowLineLo,y
	clc
lc_col
	adc #0
	sta lc_dst+1
	lda SnowLineHi,y
	adc #0
	sta lc_dst+2
	lda #$40			; octet de pixels vide...
	cpy #GROUND_Y
	bcc lc_fill
	cpy #GROUND_Y+GROUND_HEIGHT
	bcs lc_fill
	lda #$7F			; ...sauf dans le sol, que la lettre reconstitue derriere elle
lc_fill
	ldx #4
lc_clear
lc_dst
	sta $1234,x
	dex
	bpl lc_clear
	inc letter_line
	dec letter_count
	bne lc_line_loop
ld_done
	rts


;
; void LetterLand(char glyph, char col)
; La lettre est posee en LETTER_FINAL_Y : le sol de la neige suit maintenant le haut de la lettre.
;
_LetterLand
	ldy #0
	lda (sp),y
	tax
	lda GlyphProfLo,x
	sta ll_prof+1
	lda GlyphProfHi,x
	sta ll_prof+2
	ldy #2
	lda (sp),y			; col = attribut ; pixels a partir de col+1
	clc
	adc #1
	asl				; x du premier pixel = colonne * 6
	sta ll_tmp
	asl
	clc
	adc ll_tmp
	tay
	ldx #0
ll_loop
ll_prof
	lda $1234,x
	cmp #255
	bne ll_solid
	lda #GROUND_Y			; colonne vide : la neige tombe jusqu'au sol
	bne ll_store
ll_solid
	clc
	adc #LETTER_FINAL_Y
ll_store
	sta SnowGround,y
	iny
	inx
	cpx #18
	bne ll_loop
	rts
