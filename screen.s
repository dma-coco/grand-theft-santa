	.text
;
; Effets plein ecran pour le script (demo.txt) :
;   - une copie de l'image (IMAGE_BUF, 8000 octets) sert de source aux affichages progressifs
;     et au fondu d'entree ;
;   - ScrStep copie une ligne / une colonne d'octets de la copie vers l'ecran (affichage
;     progressif), ou la remplit de vide ($40) pour un effacement ;
;   - FxLevel calcule un niveau de luminosite (0 = noir .. 4 = image normale).
;
; Luminosite : l'Oric n'a pas de palette. On assombrit en eteignant les couleurs les moins
; lumineuses : a chaque niveau, les couleurs sous un seuil (FxThreshold) deviennent noires,
; sur l'echelle blanc > jaune > cyan > vert > magenta > rouge > bleu > noir (table FxRank),
; 2 crans de plus par niveau.
; (Une premiere version tramait aussi les pixels en damier ; ce n'est plus le cas.)
;
; Principe du fondu (FxLevel), octet par octet sur chaque ligne :
;   - un attribut d'encre ou de papier est remplace par sa couleur "gardee" (ou noir) ;
;   - un octet de pixels doit continuer a montrer, pour ses pixels allumes, l'encre gardee et,
;     pour ses pixels eteints, le papier garde. Selon les couleurs dont on dispose a l'ecran,
;     il suffit de : garder les pixels, les inverser, tout eteindre ou tout allumer.
;     Ces 4 possibilites s'ecrivent toutes ((octet eor X) and A) or O : la "recette" (X, A, O)
;     est recalculee a chaque changement d'attribut (FxRecipes), puis appliquee tres vite a
;     chaque octet de pixels (fx_normal / fx_inverse).
;
; Toutes les routines ci-dessous lisent la copie avec le meme decalage que l'ecran :
; adresse dans la copie = adresse ecran - (SCREEN - IMAGE_BUF), soit $28 de moins en poids fort
; (IMAGE_BUF est aligne sur une page : seul l'octet de poids fort change).
;

; (IMAGE_BUF, la copie de l'image : $7800-$973F, est defini dans main.s)
#define SCREEN		$A000

fx_row		.byt 0			; ligne en cours (FxLevel, BufGround)
fx_count	.byt 0			; compteur de lignes
fx_tmp		.byt 0			; temporaire


;
; void ScrStep(char mode, char i, char from_buffer)
; Etape i d'un affichage progressif (from_buffer = 1 : copie -> ecran) ou d'un effacement (0).
; ScrSteps recoit le nombre total d'etapes du mode :
;   0 direct  : tout l'ecran d'un coup (1 etape)
;   1 haut    : ligne i                 (200)      2 bas    : ligne 199-i   (200)
;   3 gauche  : colonne i               (40)       4 droite : colonne 39-i  (40)
;   5 centre  : lignes 99-i et 100+i    (100)
;   6 store   : ligne (i mod 25)*8 + i/25 : 25 bandes de 8 lignes remplies ensemble (200)
;   7 rideau  : colonnes 19-i et 20+i   (20)
;
; engine.s (r_screen) appelle ScrStep avec i = 0, 1, 2... jusqu'a _ScrSteps, plusieurs fois par
; image selon la vitesse demandee dans le script (afficher <mode> <vitesse>).
_ScrSteps	.byt 0			; nombre d'etapes du mode (pose par ScrStep)
ss_i		.byt 0			; etape en cours
ss_src		.byt 0			; 1 = copier depuis la copie de l'image, 0 = effacer

_ScrStep
	ldy #4
	lda (sp),y
	sta ss_src
	ldy #2
	lda (sp),y
	sta ss_i
	ldy #0
	lda (sp),y			; mode
	asl				; 2 octets par adresse dans ss_table
	tax
	lda ss_table+1,x
	pha
	lda ss_table,x
	pha
	rts				; saut au mode (adresse - 1 empilee)

ss_table
	.word ss_direct-1, ss_top-1, ss_bottom-1, ss_left-1
	.word ss_right-1, ss_center-1, ss_blinds-1, ss_curtain-1

ss_direct
	lda #1
	sta _ScrSteps
	lda #0
	sta ss_i
ss_direct_loop
	lda ss_i
	jsr DoRow
	inc ss_i
	lda ss_i
	cmp #200
	bne ss_direct_loop
	rts
ss_top
	lda #200
	sta _ScrSteps
	lda ss_i
	jmp DoRow
ss_bottom
	lda #200
	sta _ScrSteps
	lda #199
	sec
	sbc ss_i
	jmp DoRow
ss_left
	lda #40
	sta _ScrSteps
	lda ss_i
	jsr DoCol
	lda ss_src			; affichage : papier noir juste apres la partie montree,
	beq ss_left_done		; sinon ses couleurs debordent sur le reste de la ligne
	lda ss_i
	cmp #39
	beq ss_left_done
	clc
	adc #1
	jmp DoColPaper
ss_left_done
	rts
ss_right
	lda #40
	sta _ScrSteps
	lda #39
	sec
	sbc ss_i
	ldx ss_src
	bne ss_right_show
	jmp ClearEdge			; effacement : bord gauche de la zone effacee en papier noir
ss_right_show
	jmp DoCol
ss_center
	lda #100
	sta _ScrSteps
	lda #99
	sec
	sbc ss_i
	jsr DoRow
	lda #100
	clc
	adc ss_i
	jmp DoRow
ss_blinds
	lda #200
	sta _ScrSteps
	lda ss_i			; i / 25 (dans X) et i mod 25 (dans A)
	ldx #0
ss_div
	cmp #25
	bcc ss_div_done
	sbc #25
	inx
	bne ss_div
ss_div_done
	asl				; (i mod 25) * 8 + i / 25
	asl
	asl
	stx fx_tmp
	clc
	adc fx_tmp
	jmp DoRow
ss_curtain
	lda #20
	sta _ScrSteps
	lda #20
	clc
	adc ss_i
	jsr DoCol
	lda #19
	sec
	sbc ss_i
	ldx ss_src
	bne ss_right_show
	jmp ClearEdge


;
; ClearEdge : A = colonne qui devient le bord gauche de la zone effacee (qui s'etend vers la
; droite). Elle recoit "papier noir" ($10) pour que la zone effacee ne prenne pas la couleur
; du papier de l'image restante ; l'ancien bord (A+1) redevient vide. A la colonne 0, plus
; besoin de bord : tout est vide.
;
ClearEdge
	sta fx_tmp
	cmp #39
	beq ce_new
	clc
	adc #1
	jsr DoCol			; ancien bord -> vide (ss_src = 0)
ce_new
	lda fx_tmp
	beq ce_last
	jmp DoColPaper
ce_last
	jmp DoCol


;
; DoRow : A = ligne, ss_src = 1 copie / 0 efface
;
DoRow
	tay
	lda SnowLineLo,y
	sta sr_dst+1
	sta sr_src+1
	sta sr_dst2+1
	lda SnowLineHi,y
	sta sr_dst+2
	sta sr_dst2+2
	sec
	sbc #>(SCREEN-IMAGE_BUF)	; meme decalage dans la copie
	sta sr_src+2
	ldx #39
	lda ss_src
	beq sr_fill
sr_copy
sr_src
	lda $1234,x
sr_dst
	sta $1234,x
	dex
	bpl sr_copy
	rts
sr_fill
	lda #$40
sr_fill_loop
sr_dst2
	sta $1234,x
	dex
	bpl sr_fill_loop
	rts


;
; DoColPaper : A = colonne d'octets, remplie d'attributs "papier noir" ($10)
;
DoColPaper
	clc
	adc #<SCREEN
	sta dp_dst+1
	lda #>SCREEN
	adc #0
	sta dp_dst+2
	ldx #200
dp_loop
	lda #$10
dp_dst
	sta $1234
	clc
	lda dp_dst+1
	adc #40
	sta dp_dst+1
	bcc dp_next
	inc dp_dst+2
dp_next
	dex
	bne dp_loop
	rts


;
; DoCol : A = colonne d'octets, ss_src = 1 copie / 0 efface
;
DoCol
	clc
	adc #<SCREEN
	sta sc_dst+1
	sta sc_src+1
	lda #>SCREEN
	adc #0
	sta sc_dst+2
	sec
	sbc #>(SCREEN-IMAGE_BUF)
	sta sc_src+2
	lda #200
	sta fx_count
sc_loop
	lda #$40
	ldx ss_src
	beq sc_dst
sc_src
	lda $1234
sc_dst
	sta $1234
	clc				; ligne suivante (+40)
	lda sc_dst+1
	adc #40
	sta sc_dst+1
	sta sc_src+1
	bcc sc_next
	inc sc_dst+2
	inc sc_src+2
sc_next
	dec fx_count
	bne sc_loop
	rts


;
; void FxLevel(char level, char from_buffer)
; from_buffer = 1 : ecran = copie au niveau level (fondu d'entree)
; from_buffer = 0 : l'ecran lui-meme passe au niveau level (fondu de sortie : en partant de
;                   l'ecran deja assombri, le resultat est le meme qu'en partant de l'image)
;
fx_T		.byt 0			; rang de luminosite minimal garde
fx_I		.byt 0			; encre et papier de la source...
fx_P		.byt 0
fx_Ip		.byt 0			; ...et ceux ecrits a l'ecran
fx_Pp		.byt 0
fx_b		.byt 0			; octet source en cours
fx_ysave	.byt 0			; sauvegarde de Y (colonne) pendant FxRecipes
fx_st		.byt 0			; couleurs voulues : pixels allumes / eteints
fx_ct		.byt 0
fx_e1		.byt 0			; couleurs disponibles : bit a 1 / bit a 0
fx_e0		.byt 0
fx_sb		.byt 0			; bit choisi pour les pixels allumes (essai normal)
fx_cb		.byt 0			; bit choisi pour les pixels eteints (essai normal)
fx_sb2		.byt 0			; idem, essai en video inverse
fx_cb2		.byt 0
fx_ok		.byt 0			; 1 si la couleur trouvee est exacte
fx_v		.byt 0			; masque "or" de la recette ($40 ou $C0 + pixels)
fx_rank		.byt 0			; temporaire de FxPick
fx_attr_mask	.byt 0			; $FF au niveau 4, $7F sinon (enleve la video inverse des attributs)
rn_x		.byt 0			; recette pour un octet normal : ((b eor x) and a) or o
rn_a		.byt 0
rn_o		.byt 0
ri_x		.byt 0			; ...pour un octet inverse
ri_a		.byt 0
ri_o		.byt 0

_FxLevel
	ldy #0
	lda (sp),y
	tax
	lda FxThreshold,x
	sta fx_T
	lda #$FF			; fx_attr_inv : une case d'attribut en video inverse affiche
	cpx #4				; 7-papier (blanc sur papier noir) ; sous le niveau 4 on enleve
	beq fx_mask_ok			; l'inversion pour qu'elle s'assombrisse avec le papier
	lda #$7F
fx_mask_ok
	sta fx_attr_mask
	ldy #2
	lda (sp),y
	beq fx_in_place
	lda #>IMAGE_BUF
	bne fx_src_ok
fx_in_place
	lda #>SCREEN
fx_src_ok
	sta fx_src+2
	lda #0				; (IMAGE_BUF et SCREEN sont alignes sur une page)
	sta fx_src+1
	sta fx_dst+1
	lda #>SCREEN
	sta fx_dst+2
	lda #0
	sta fx_row

fx_line
	lda #7				; debut de ligne : blanc sur noir, dans la source comme a l'ecran
	sta fx_I			; (aucun octet ne porte ces couleurs : on ne peut pas les changer)
	sta fx_Ip
	lda #0
	sta fx_P
	sta fx_Pp
	jsr FxRecipes
	ldy #0
fx_byte					; bits 7-6 de l'octet : 01 pixels, 11 pixels inverses, x0 attribut
fx_src
	lda $1234,y
	sta fx_b
	and #$C0
	cmp #$40
	beq fx_normal
	cmp #$C0
	beq fx_inverse
	lda fx_b			; attribut
	and #$18
	beq fx_ink
	cmp #$10
	beq fx_paper
	lda fx_b			; autre attribut : inchange (sauf l'inversion, voir fx_attr_inv)
	and fx_attr_mask
	jmp fx_put
fx_normal
	lda fx_b
	eor rn_x
	and rn_a
	ora rn_o
	jmp fx_put
fx_inverse
	lda fx_b
	eor ri_x
	and ri_a
	ora ri_o
	jmp fx_put
fx_ink					; nouvelle encre : on l'assombrit et on refait les recettes
	lda fx_b
	and #7
	sta fx_I
	jsr FxKeep
	sta fx_Ip
	sty fx_ysave
	jsr FxRecipes
	ldy fx_ysave
	lda fx_b
	and #$F8
	and fx_attr_mask
	ora fx_Ip
	jmp fx_put
fx_paper				; nouveau papier : idem
	lda fx_b
	and #7
	sta fx_P
	jsr FxKeep
	sta fx_Pp
	sty fx_ysave
	jsr FxRecipes
	ldy fx_ysave
	lda fx_b
	and #$F8
	and fx_attr_mask
	ora fx_Pp
fx_put
fx_dst
	sta $1234,y
	iny
	cpy #40
	beq fx_line_end
	jmp fx_byte
fx_line_end

	clc				; ligne suivante
	lda fx_src+1
	adc #40
	sta fx_src+1
	bcc fx_src_ok2
	inc fx_src+2
fx_src_ok2
	clc
	lda fx_dst+1
	adc #40
	sta fx_dst+1
	bcc fx_dst_ok
	inc fx_dst+2
fx_dst_ok
	inc fx_row
	lda fx_row
	cmp #200
	beq fx_done
	jmp fx_line
fx_done
	rts


; A = couleur -> A = la meme si elle est assez claire, sinon 0 (X modifie)
FxKeep
	tax
	lda FxRank,x
	cmp fx_T
	bcc fk_black
	txa
	rts
fk_black
	lda #0
	rts


; Recalcule les deux recettes (octet normal / inverse) pour l'encre et le papier courants
FxRecipes
	lda fx_I			; octet normal : allume = encre, eteint = papier
	jsr FxKeep
	sta fx_st
	lda fx_P
	jsr FxKeep
	sta fx_ct
	jsr FxRecipe
	lda fx_e1			; (FxRecipe laisse x, a, o dans fx_e1, fx_e0, fx_v)
	sta rn_x
	lda fx_e0
	sta rn_a
	lda fx_v
	sta rn_o

	lda #7				; octet inverse : allume = 7-encre, eteint = 7-papier
	sec
	sbc fx_I
	jsr FxKeep
	sta fx_st
	lda #7
	sec
	sbc fx_P
	jsr FxKeep
	sta fx_ct
	jsr FxRecipe
	lda fx_e1
	sta ri_x
	lda fx_e0
	sta ri_a
	lda fx_v
	sta ri_o
	rts


; Cherche comment afficher fx_st (pixels allumes) et fx_ct (eteints) avec fx_Ip / fx_Pp :
; en normal (bit 1 = encre, bit 0 = papier) ou en inverse (7-encre, 7-papier).
; Sortie : fx_e1 = masque eor, fx_e0 = masque and, fx_v = masque or ($40 + bit inverse)
FxRecipe
	lda fx_Ip			; essai en normal
	sta fx_e1
	lda fx_Pp
	sta fx_e0
	lda fx_st
	jsr FxPick
	sty fx_sb
	stx fx_ok
	lda fx_ct
	jsr FxPick0
	sty fx_cb
	txa
	and fx_ok
	bne fr_normal
	lda #7				; essai en inverse
	sec
	sbc fx_Ip
	sta fx_e1
	lda #7
	sec
	sbc fx_Pp
	sta fx_e0
	lda fx_st
	jsr FxPick
	sty fx_sb2
	stx fx_ok
	lda fx_ct
	jsr FxPick0
	sty fx_cb2
	txa
	and fx_ok
	beq fr_normal			; aucun n'est exact : normal, au plus proche du noir
	lda fx_sb2
	sta fx_sb
	lda fx_cb2
	sta fx_cb
	lda #$C0
	bne fr_encode
fr_normal
	lda #$40
fr_encode
	sta fx_v
	lda fx_sb			; index = allume * 2 + eteint
	asl
	ora fx_cb
	tax
	lda RecX,x
	sta fx_e1
	lda RecA,x
	sta fx_e0
	lda RecO,x
	ora fx_v
	sta fx_v
	rts


; A = couleur voulue ; fx_e1 / fx_e0 = couleurs du bit a 1 / a 0
; -> Y = bit a utiliser, X = 1 si la couleur est exacte (sinon : la plus sombre des deux)
FxPick
	cmp fx_e1
	beq fp_one
	cmp fx_e0
	beq fp_zero
	jmp fp_far
; idem pour les pixels eteints : a egalite, on prefere le bit a 0. Ainsi, quand l'encre et le
; papier ont la meme couleur, les pixels restent tels quels (et non tous allumes) : au niveau 4,
; le fondu redonne exactement les octets de l'image (un lutin qui remet l'encre en blanc sur la
; ligne ne fait pas apparaitre de trait).
FxPick0
	cmp fx_e0
	beq fp_zero
	cmp fx_e1
	beq fp_one
fp_far
	ldx fx_e1
	lda FxRank,x
	sta fx_rank
	ldx fx_e0
	lda FxRank,x
	ldx #0
	cmp fx_rank
	bcs fp_one_x			; le bit a 1 donne la couleur la plus sombre
	ldy #0
	rts
fp_one_x
	ldy #1
	rts
fp_one
	ldy #1
	ldx #1
	rts
fp_zero
	ldy #0
	ldx #1
	rts


; rang de luminosite de chaque couleur Oric (0 noir 1 rouge 2 vert 3 jaune 4 bleu 5 magenta 6 cyan 7 blanc)
FxRank
	.byt 0,2,4,6,1,3,5,7
; rang minimal garde pour chaque niveau 0..4
FxThreshold
	.byt 8,7,5,3,0
; recettes (allume, eteint) -> (00) aucun pixel, (01) pixels inverses, (10) pixels gardes, (11) tous
RecX
	.byt 0,$3F,0,0
RecA
	.byt 0,$3F,$3F,0
RecO
	.byt 0,0,0,$3F


;
; void BufInk(char row) : dans la copie, encre noire en debut de ligne -> encre blanche,
; a partir de la ligne row (pour que la neige se voie dans une zone noire)
;
_BufInk
	ldy #0
	lda (sp),y
	tay
bi_loop
	lda SnowLineLo,y
	sta bi_ptr+1
	sta bi_ptr2+1
	lda SnowLineHi,y
	sec
	sbc #>(SCREEN-IMAGE_BUF)
	sta bi_ptr+2
	sta bi_ptr2+2
bi_ptr
	lda $1234
	bne bi_next
	lda #7
bi_ptr2
	sta $1234
bi_next
	iny
	cpy #200
	bne bi_loop
	rts


;
; void BufGround(char row, char height, char ink) : sol (pixels allumes, colonnes 1-39) dans la copie ;
; ink = attribut d'encre pose en colonne 0 (la couleur du sol), 255 = colonne 0 inchangee (sol blanc
; si la ligne commence en encre blanche)
;
_BufGround
	ldy #0
	lda (sp),y
	sta fx_row
	ldy #2
	lda (sp),y
	sta fx_count
	ldy #4
	lda (sp),y
	sta fx_tmp
bg_line
	ldy fx_row
	lda SnowLineLo,y
	sta bg_ptr+1
	sta bg_ink+1
	lda SnowLineHi,y
	sec
	sbc #>(SCREEN-IMAGE_BUF)
	sta bg_ptr+2
	sta bg_ink+2
	lda #$7F
	ldx #39
bg_loop
bg_ptr
	sta $1234,x
	dex
	bne bg_loop
	lda fx_tmp			; encre en colonne 0 (255 : la colonne 0 n'est pas touchee)
	bmi bg_next
bg_ink
	sta $1234
bg_next
	inc fx_row
	dec fx_count
	bne bg_line
	rts
