	.text
;
; Les lutins et les objets (donnees : datas\lutins.s + _LutinsData, generes par tools\gen_lutins.py)
;
; Jusqu'a 8 lutins vivent en arriere-plan, comme le texte defilant : le script les place, les
; fait courir ou sauter (commandes lutin, lutin_course, lutin_saut, lutin_cache) et continue
; aussitot ; ElfStep les fait avancer a chaque image.
;   - course : la figure change toutes les 5 images (RUN 1 a 6), le lutin avance d'une colonne
;     toutes les <vitesse> images jusqu'a la colonne demandee ;
;   - objet (sucre d'orge, piece, cadeaux) : il occupe une place de lutin, garde sa figure
;     et sa taille, et peut lui aussi courir (glisser) et sauter (etre lance) ;
;   - saut : une table (datas\script.s, JumpTable_n) donne pour chaque image la hauteur
;     (bits 0-5) et la figure (bits 6-7 : 0 en l'air, 1 reception) ; 255 = fin, au sol.
;   Debout et en saut, un lutin regarde vers la gauche (figures ELF_LEFT, retournees par
;   gen_lutins.py) ; il court vers la droite (RUN 1 a 6, communes aux lutins sur decor).
; Les figures sont dessinees opaques (la page est noire) : on efface seulement la partie de
; l'ancienne figure que la nouvelle ne recouvre pas. Les colonnes sont signees (-8 a 39) : un
; lutin peut entrer par le bord gauche, il est coupe aux bords de l'ecran.
;
; ElfStep fonctionne en deux passes :
;   1. mouvement (tous les lutins) : course, animation, saut -> met el_dirty si l'image change
;   2. dessin (ELF_BUDGET lutins "sales" au plus) : EraseOld puis DrawElf, a tour de role
;
; Pourquoi BIAS : une colonne -3 s'ecrit 253 en octet ; comparer 253 et 10 "sans signe" donnerait
; un resultat faux. En ajoutant 16 a toutes les colonnes, -8..39 devient 8..55 : tout est positif
; et les comparaisons ordinaires (cmp / bcc) fonctionnent. L'ecran correspond alors a [16, 56).
;
; Les tables el_xxx ont une case par lutin, indexee par X (numero du lutin, 0 a 7).
;

#define ELF_COUNT	8
#define ELF_RUN_FRAMES	6
#define ELF_JUMP1	6
#define ELF_LEFT	7		; debout, tourne vers la gauche (page noire) ; 8, 9 : en l'air, reception
#define ELF_ANIM	5		; images par figure de course
#define BIAS		16		; colonnes decalees de 16 pour les comparer sans signe
#define ELF_BUDGET	2		; lutins redessines au plus par image
#define ELF_DECOR	2		; el_kind : lutin sur decor (lutin_chute, voir plus bas)
#define DECOR_TOP	40		; lignes des lutins sur decor decalees de 40 : -40..215 -> 0..255

el_vis		.byt 0,0,0,0,0,0,0,0	; 1 : le lutin est a l'ecran
el_col		.byt 0,0,0,0,0,0,0,0	; colonne (signee)
el_row		.byt 0,0,0,0,0,0,0,0	; ligne du haut
el_base		.byt 0,0,0,0,0,0,0,0	; ligne du haut au sol
el_frame	.byt 0,0,0,0,0,0,0,0	; figure affichee (numero dans ElfFrameLo/Hi)
el_runf		.byt 0,0,0,0,0,0,0,0	; figure de course (0-5)
el_dest		.byt 0,0,0,0,0,0,0,0	; colonne visee
el_speed	.byt 0,0,0,0,0,0,0,0	; images par colonne pendant la course
el_mcnt		.byt 0,0,0,0,0,0,0,0	; compte a rebours avant la prochaine colonne
el_acnt		.byt 0,0,0,0,0,0,0,0	; compte a rebours avant la prochaine figure de course
el_jlo		.byt 0,0,0,0,0,0,0,0	; saut en cours : adresse dans la table (el_jhi = 0 : aucun)
el_jhi		.byt 0,0,0,0,0,0,0,0
el_dirty	.byt 0,0,0,0,0,0,0,0	; a redessiner
el_drawn	.byt 0,0,0,0,0,0,0,0	; dessine a l'ecran en (el_ocol, el_orow)
el_ocol		.byt 0,0,0,0,0,0,0,0
el_orow		.byt 0,0,0,0,0,0,0,0
el_w		.byt 0,0,0,0,0,0,0,0	; taille de la figure (lutin 9 x 35, objet : la sienne)
el_h		.byt 0,0,0,0,0,0,0,0
el_ow		.byt 0,0,0,0,0,0,0,0	; taille de la figure dessinee a l'ecran
el_oh		.byt 0,0,0,0,0,0,0,0
el_kind		.byt 0,0,0,0,0,0,0,0	; 0 = lutin (figures animees), 1 = objet (figure fixe),
					; 2 = lutin sur decor (ELF_DECOR : lutin_chute)
el_reset	.byt 0,0,0,0,0,0,0,0	; 1 : replace, l'ancienne figure s'efface en entier
cur_w		.byt 0			; taille utilisee par EraseOld / DrawElf
cur_h		.byt 0

el_i		.byt 0			; lutin en cours
el_rr		.byt 0			; premier lutin a dessiner a l'image suivante
el_budget	.byt 0			; dessins encore permis cette image
el_left		.byt 0			; lutins restant a examiner dans la passe de dessin
el_any		.byt 0			; au moins un lutin a redessiner ?
_ElfSnow	.byt 0			; 1 : ElfStep a deja fait bouger la neige cette image
es_a		.byt 0			; EraseSpan : colonnes [es_a, es_b) decalees de BIAS
es_b		.byt 0
es_row		.byt 0			; premiere ligne a effacer
es_n		.byt 0			; nombre de lignes
es_cnt		.byt 0			; nombre d'octets par ligne
ed_cnt		.byt 0			; DrawElf : octets visibles par ligne
ed_k		.byt 0			; lignes restant a dessiner


;
; Commandes du script (le moteur lit les parametres avec GetByte)
;

; lutin / objet <n> <colonne> <ligne du haut> <figure> : place le lutin (ELF_LEFT) ou l'objet
ElfPlace
	jsr GetByte
	tax
	jsr GetByte
	sta el_col,x
	sta el_dest,x
	jsr GetByte
	sta el_row,x
	sta el_base,x
	lda el_drawn,x			; deja a l'ecran : l'ancienne figure s'effacera en entier
	sta el_reset,x
	jsr GetByte
	sta el_frame,x
	tay
	lda ElfFrameW,y
	sta el_w,x
	lda ElfFrameH,y
	sta el_h,x
	lda #0
	cpy #OBJ_FIRST
	bcc ep_kind
	lda #1
ep_kind
	sta el_kind,x
	lda #0
	sta el_runf,x
	sta el_jhi,x
	lda #1
	sta el_vis,x
	sta el_dirty,x
	rts

; lutin_course <n> <colonne> <vitesse>
ElfRun
	jsr GetByte
	tax
	jsr GetByte
	sta el_dest,x
	jsr GetByte
	sta el_speed,x
	sta el_mcnt,x
	lda #ELF_ANIM
	sta el_acnt,x
	rts

; lutin_saut <n> <numero de table>
ElfJump
	jsr GetByte
	tax
	jsr GetByte
	tay
	lda _JumpLo,y
	sta el_jlo,x
	lda _JumpHi,y
	sta el_jhi,x
	rts

; lutin_cache <n>
ElfHide
	jsr GetByte
	tax
	lda #0
	sta el_vis,x
	sta el_jhi,x
	lda #1
	sta el_dirty,x
	rts

; l'ecran est redessine en entier (afficher, cls) : les lutins sont oublies
ElfForget
	ldx #ELF_COUNT-1
	lda #0
ef_loop
	sta el_vis,x
	sta el_drawn,x
	sta el_dirty,x
	sta el_jhi,x
	dex
	bpl ef_loop
	rts


;
; ElfStep : une image pour tous les lutins (appele par ScriptFrame)
;
ElfStep
	lda #0
	sta _ElfSnow
	sta el_any
	ldx #ELF_COUNT-1
est_loop
	lda el_vis,x
	bne est_alive
	jmp est_next
est_alive
	; --- course ---
	lda el_col,x
	cmp el_dest,x
	beq est_jump
	dec el_mcnt,x			; avance d'une colonne toutes les <vitesse> images
	bne est_anim
	lda el_speed,x
	sta el_mcnt,x
	lda #1
	sta el_dirty,x
	lda el_col,x			; vers la droite ou vers la gauche (comparaison signee)
	sec
	sbc el_dest,x
	bvc est_sign
	eor #$80
est_sign
	bmi est_right
	dec el_col,x
	jmp est_moved
est_right
	inc el_col,x
est_moved
	lda el_col,x			; arrive : debout
	cmp el_dest,x
	bne est_anim
	lda #0
	sta el_runf,x
	lda #ELF_LEFT
	bne est_setframe
est_anim
	dec el_acnt,x			; figure suivante toutes les 5 images
	bne est_jump
	lda #ELF_ANIM
	sta el_acnt,x
	ldy el_runf,x
	iny
	cpy #ELF_RUN_FRAMES
	bcc est_runf
	ldy #0
est_runf
	tya
	sta el_runf,x
est_setframe
	ldy el_kind,x			; un objet garde sa figure
	bne est_jump
	ldy el_jhi,x			; en l'air : c'est le saut qui choisit la figure
	bne est_jump
	sta el_frame,x
	lda #1
	sta el_dirty,x

	; --- saut ---
est_jump
	lda el_kind,x			; lutin sur decor : chute et sol (DecorPhys)
	cmp #ELF_DECOR
	bne est_jump2
	jsr DecorPhys
	jmp est_next
est_jump2
	lda el_jhi,x
	beq est_next
	sta est_rd+2
	lda el_jlo,x
	sta est_rd+1
est_rd
	lda $1234
	cmp #255
	bne est_air
	lda #0				; fin du saut : au sol
	sta el_jhi,x
	lda el_base,x
	sta el_row,x
	ldy el_kind,x
	bne est_landed
	lda #ELF_LEFT
	sta el_frame,x
est_landed
	lda #1
	sta el_dirty,x
	jmp est_next
est_air
	pha
	ldy el_kind,x			; un objet garde sa figure
	bne est_same_frame
	asl				; bits 6-7 -> figure de saut
	rol
	rol
	and #3
	clc
	adc #ELF_LEFT+1
	cmp el_frame,x
	beq est_same_frame
	sta el_frame,x
	lda #1
	sta el_dirty,x
est_same_frame
	pla
	and #$3F
	sta es_n
	lda el_base,x
	sec
	sbc es_n
	cmp el_row,x
	beq est_same_row
	sta el_row,x
	lda #1
	sta el_dirty,x
est_same_row
	inc el_jlo,x
	bne est_next
	inc el_jhi,x
est_next
	lda el_dirty,x
	ora el_any
	sta el_any
	dex
	bmi est_draw
	jmp est_loop

	; --- dessin des lutins qui ont change (la neige passe d'abord derriere) ---
	; Au plus ELF_BUDGET lutins par image (un lutin coute ~6500 cycles, une image en a 20000) ;
	; les autres attendent l'image suivante, a tour de role : la demo garde son rythme (et
	; reste en phase avec la musique), les lutins en trop bougent un peu moins souvent.
est_draw
	lda el_any
	bne est_go
	rts
est_go
	jsr Hide
	lda #ELF_BUDGET
	sta el_budget
	lda #ELF_COUNT
	sta el_left
	ldx el_rr
est_dloop
	lda el_dirty,x
	beq est_dnext
	stx el_i
	lda #0
	sta el_dirty,x
	jsr ElfErase
	ldx el_i
	lda el_vis,x
	beq est_gone
	jsr ElfDraw
	ldx el_i
	lda el_col,x
	sta el_ocol,x
	lda el_row,x
	sta el_orow,x
	lda el_w,x
	sta el_ow,x
	lda el_h,x
	sta el_oh,x
	lda #1
	sta el_drawn,x
	bne est_counted
est_gone
	lda #0
	sta el_drawn,x
est_counted
	ldx el_i
	dec el_budget
	beq est_full
est_dnext
	inx				; lutin suivant (en boucle)
	cpx #ELF_COUNT
	bcc est_dok
	ldx #0
est_dok
	dec el_left
	bne est_dloop
	beq est_done
est_full
	inx				; budget epuise : on reprendra au lutin suivant
	cpx #ELF_COUNT
	bcc est_rr
	ldx #0
est_rr
	stx el_rr
est_done
	lda sc_snow
	beq est_rts
	lda #1
	sta _ElfSnow
	jmp Show
est_rts
	rts


; effacement / dessin selon le type : opaque sur page noire, ou sur decor (DecorErase / DecorDraw)
ElfErase
	lda el_kind,x
	cmp #ELF_DECOR
	beq ee_decor
	jmp EraseOld
ee_decor
	jmp DecorErase
ElfDraw
	lda el_kind,x
	cmp #ELF_DECOR
	beq ed_decor
	jmp DrawElf
ed_decor
	lda #1				; un lutin sur decor coute deux fois plus : il epuise le budget
	sta el_budget			; de l'image (est_counted le fait passer a 0)
	jmp DecorDraw

;
; EraseOld (X = el_i) : efface ce que la nouvelle figure ne recouvre pas
; Comme la figure est opaque, ce qu'elle recouvre sera de toute facon reecrit par DrawElf :
; on n'efface que la difference entre l'ancien rectangle et le nouveau (bande du haut ou du
; bas si le lutin monte / descend, bande de gauche ou de droite s'il avance), d'ou le gain.
;
EraseOld
	lda el_drawn,x
	bne eo_go
	rts
eo_go
	lda el_ow,x			; taille de la figure a l'ecran
	sta cur_w
	lda el_oh,x
	sta cur_h
	lda el_reset,x			; replace : tout l'ancien rectangle
	beq eo_noreset
	lda #0
	sta el_reset,x
	beq eo_all
eo_noreset
	lda el_vis,x			; lutin cache : tout l'ancien rectangle
	bne eo_diff
eo_all
	lda el_orow,x
	sta es_row
	lda cur_h
	sta es_n
	jmp eo_full
eo_diff
	; lignes de l'ancienne figure au-dessus ou au-dessous de la nouvelle : en entier
	lda el_row,x
	cmp el_orow,x
	beq eo_cols
	bcc eo_up
	; la figure descend : lignes orow .. min(orow + H, row) - 1
	lda el_orow,x
	sta es_row
	lda el_row,x
	sec
	sbc el_orow,x
	cmp cur_h
	bcc eo_down_n
	lda cur_h
eo_down_n
	sta es_n
	jsr eo_span_full
	jmp eo_cols
eo_up
	; la figure monte : lignes max(orow, row + H) .. orow + H - 1
	lda el_row,x
	clc
	adc cur_h
	cmp el_orow,x
	bcs eo_up_ok
	lda el_orow,x
eo_up_ok
	sta es_row
	lda el_orow,x
	clc
	adc cur_h
	sec
	sbc es_row
	sta es_n
	jsr eo_span_full

	; lignes communes : colonnes de l'ancienne figure hors de la nouvelle
eo_cols
	ldx el_i
	lda el_col,x
	cmp el_ocol,x
	beq eo_rts
	lda el_row,x			; lignes communes : max(row, orow) .. min(row, orow) + H - 1
	cmp el_orow,x
	bcs eo_c1
	lda el_orow,x
eo_c1
	sta es_row
	lda el_row,x
	cmp el_orow,x
	bcc eo_c2
	lda el_orow,x
eo_c2
	clc
	adc cur_h
	sec
	sbc es_row
	beq eo_rts
	bcc eo_rts
	sta es_n
	lda el_ocol,x			; [ocol, ocol + W) moins [col, col + W)
	clc
	adc #BIAS
	sta es_a
	clc
	adc cur_w
	sta es_b
	lda el_col,x
	clc
	adc #BIAS
	cmp es_a
	bcc eo_left
	sta es_b			; vers la droite : on garde [ocol, col)
	jmp EraseSpan
eo_left
	clc				; vers la gauche : on garde [col + W, ocol + W)
	adc cur_w
	sta es_a
	jmp EraseSpan
eo_rts
	rts

eo_span_full
	lda es_n
	beq eo_rts
	ldx el_i
eo_full
	lda el_ocol,x
	clc
	adc #BIAS
	sta es_a
	clc
	adc cur_w
	sta es_b
	; (on continue dans EraseSpan)

;
; EraseSpan : met $40 (vide) dans les colonnes [es_a, es_b) (decalees de BIAS) des lignes
; es_row .. es_row + es_n - 1, sans sortir de l'ecran
;
EraseSpan
	lda es_a
	cmp #BIAS
	bcs es_a_ok
	lda #BIAS
	sta es_a
es_a_ok
	lda es_b
	cmp #BIAS+40
	bcc es_b_ok
	lda #BIAS+40
	sta es_b
es_b_ok
	lda es_b
	sec
	sbc es_a
	beq es_rts
	bcc es_rts
	sta es_cnt
	lda es_a
	sec
	sbc #BIAS
	sta es_a
es_line
	ldy es_row
	lda SnowLineLo,y
	clc
	adc es_a
	sta es_dst+1
	lda SnowLineHi,y
	adc #0
	sta es_dst+2
	ldx es_cnt
	dex
	lda #$40
es_byte
es_dst
	sta $1234,x
	dex
	bpl es_byte
	inc es_row
	dec es_n
	bne es_line
es_rts
	rts


;
; DrawElf (X = el_i) : dessine la figure el_frame en (el_col, el_row), coupee aux bords
;
DrawElf
	lda el_w,x
	sta cur_w
	lda el_h,x
	sta cur_h
	ldy el_frame,x
	lda ElfFrameLo,y
	sta ed_src+1
	lda ElfFrameHi,y
	sta ed_src+2
	lda el_row,x
	sta es_row
	lda el_col,x			; colonnes [col, col + W) decalees, coupees a [0, 40)
	clc
	adc #BIAS
	sta es_a
	clc
	adc cur_w
	sta es_b
	lda es_a
	cmp #BIAS
	bcs ed_a_ok
	lda #BIAS			; coupe a gauche : on saute le debut de chaque ligne
	sec
	sbc es_a
	clc
	adc ed_src+1
	sta ed_src+1
	bcc ed_skip_ok
	inc ed_src+2
ed_skip_ok
	lda #BIAS
	sta es_a
ed_a_ok
	lda es_b
	cmp #BIAS+40
	bcc ed_b_ok
	lda #BIAS+40
	sta es_b
ed_b_ok
	lda es_b
	sec
	sbc es_a
	beq ed_rts
	bcc ed_rts
	sta ed_cnt
	lda es_a
	sec
	sbc #BIAS
	sta es_a
	lda cur_h
	sta ed_k
ed_line
	ldy es_row
	lda SnowLineLo,y
	clc
	adc es_a
	sta ed_dst+1
	lda SnowLineHi,y
	adc #0
	sta ed_dst+2
	ldx ed_cnt
	dex
ed_byte
ed_src
	lda $1234,x
ed_dst
	sta $1234,x
	dex
	bpl ed_byte
	clc				; ligne suivante de la figure
	lda ed_src+1
	adc cur_w
	sta ed_src+1
	bcc ed_src_ok
	inc ed_src+2
ed_src_ok
	inc es_row
	dec ed_k
	bne ed_line
ed_rts
	rts


; ============================================================================================
;  Lutins sur decor (commande lutin_chute) : el_kind = ELF_DECOR
; ============================================================================================
;
; Sur une image (fond_ville), un lutin ne peut pas etre dessine sur du noir : il cacherait le
; decor, et l'effacer laisserait un trou. Le decor est donc repris dans la copie de l'image
; (IMAGE_BUF), restee intacte : les figures de ces lutins ne sont pas decompressees dans la copie
; mais en DECOR_FRAMES (main.s : a la place de fond_mere compresse, qui ne
; sert plus) : RUN 1 a 6 et JUMP 1, soit 7 figures (EnsureDecorElves, engine.s).
;   - dessin (DecorDraw) : chaque octet du rectangle du lutin recoit l'octet de la figure, ou
;     celui du decor (la copie) la ou la figure est vide ($40). Un attribut de la figure ne
;     remplace pas un attribut du decor : sinon la couleur du decor (son papier, par exemple)
;     changerait sur toute la suite de la ligne ;
;   - effacement (DecorErase) : seule la partie de l'ancien rectangle que le nouveau ne
;     recouvre pas est reprise dans la copie.
; Le lutin peut sortir de l'ecran par les 4 bords : il est coupe (RectOf).
; Ses lignes sont decalees de DECOR_TOP (40) pour qu'il puisse commencer au-dessus de l'ecran :
; el_row = ligne du haut + 40.
;
; Mouvement (DecorPhys, a chaque image) :
;   - en l'air (el_base = 1) : la vitesse de chute el_jlo augmente d'une ligne par image
;     (jusqu'a 6) ; au contact du sol, il se pose et court vers la droite (el_dest = 40) ;
;   - au sol : il suit le sol colonne par colonne (montee, ou descente de 6 lignes au plus) ;
;     si le sol se derobe davantage, il retombe ;
;   - sorti a droite (colonne 40) ou en bas : il disparait.
; Le sol vient d'une table calculee par tools\gen_script.py pour l'image chargee (GroundTable_n) :
; pour chaque colonne -8..39 du lutin, la ligne du haut (+40) qu'il a quand ses pieds (colonnes
; 3 a 5 de la figure) touchent le premier octet non vide de l'image ; 255 = pas de sol.
; Un seul lutin sur decor est redessine par image (ElfDraw), les autres a tour de role.

#define D_SCR	$56			; pointeurs en page zero (les memes qu'Unpack, jamais en meme temps)
#define D_SRC	$58
#define D_CPY	$5A
#define D_T	$5C			; octet de la figure en cours

r_c0		.byt 0			; RectOf : colonnes [r_c0, r_c1) et lignes [r_r0, r_r1) visibles
r_c1		.byt 0
r_r0		.byt 0
r_r1		.byt 0
o_c0		.byt 0			; ancien rectangle (DecorErase)
o_c1		.byt 0
o_r0		.byt 0
o_r1		.byt 0
n_c0		.byt 0			; nouveau rectangle (DecorErase)
n_c1		.byt 0
n_r0		.byt 0
n_r1		.byt 0
dk_col		.byt 0			; RectOf : colonne (signee)
dk_r0		.byt 0			; DecorErase : lignes communes a l'ancien et au nouveau rectangle
dk_r1		.byt 0
dk_g		.byt 0			; sol sous le lutin
dk_a		.byt 0			; DecorErase : colonnes a reprendre [dk_a, dk_b)
dk_b		.byt 0

DecorFrameLo	.byt <DECOR_FRAMES, <(DECOR_FRAMES+315), <(DECOR_FRAMES+630), <(DECOR_FRAMES+945)
		.byt <(DECOR_FRAMES+1260), <(DECOR_FRAMES+1575), <(DECOR_FRAMES+1890)
DecorFrameHi	.byt >DECOR_FRAMES, >(DECOR_FRAMES+315), >(DECOR_FRAMES+630), >(DECOR_FRAMES+945)
		.byt >(DECOR_FRAMES+1260), >(DECOR_FRAMES+1575), >(DECOR_FRAMES+1890)

; lutin_chute <n> <colonne> <vitesse> <table du sol> : le lutin apparait au-dessus de l'ecran,
; tombe, puis court vers la droite le long du sol
ElfFall
	jsr GetByte
	tax
	jsr GetByte
	sta el_col,x
	sta el_dest,x			; pas de course pendant la premiere chute
	jsr GetByte
	sta el_speed,x
	sta el_mcnt,x
	jsr GetByte			; table du sol de l'image en cours
	tay
	lda _GroundLo,y
	sta dp_gnd+1
	lda _GroundHi,y
	sta dp_gnd+2
	lda #DECOR_TOP-ELF_HEIGHT	; juste au-dessus de l'ecran
	sta el_row,x
	lda #1
	sta el_base,x			; en l'air
	sta el_vis,x
	sta el_dirty,x
	lda #0
	sta el_jlo,x			; vitesse de chute
	sta el_jhi,x
	sta el_runf,x
	lda #ELF_DECOR
	sta el_kind,x
	lda #ELF_JUMP1			; figure "en l'air"
	sta el_frame,x
	lda #ELF_ANIM
	sta el_acnt,x
	lda #ELF_WIDTH
	sta el_w,x
	lda #ELF_HEIGHT
	sta el_h,x
	rts

; DecorPhys (X = lutin) : chute, sol, sortie
DecorPhys
	lda el_col,x			; colonne -8..39 -> 0..47 ; 40 (sorti a droite) -> 48
	clc
	adc #8
	cmp #48
	bcs dp_gone
	tay
dp_gnd
	lda $1234,y			; sol sous le lutin (table GroundTable_n)
	sta dk_g
	lda el_base,x
	beq dp_ground
	lda el_jlo,x			; --- en l'air : la chute accelere ---
	cmp #6
	bcs dp_vmax
	inc el_jlo,x
dp_vmax
	lda el_row,x
	clc
	adc el_jlo,x
	bcs dp_gone			; sous l'ecran
	cmp dk_g
	bcc dp_fall
	lda dk_g			; pose : il se met a courir vers la droite
	sta el_row,x
	lda #0
	sta el_base,x
	sta el_jlo,x
	lda #40
	sta el_dest,x
	jmp dp_frame
dp_fall
	sta el_row,x
	cmp #DECOR_TOP+200
	bcs dp_gone			; sorti par le bas
	lda #ELF_JUMP1
	sta el_frame,x
	bne dp_dirty
dp_ground				; --- au sol ---
	lda dk_g
	sec
	sbc el_row,x			; > 0 : le sol descend
	beq dp_frame
	bcc dp_set			; il monte : on suit
	cmp #7
	bcc dp_set			; il descend un peu : on suit
	lda #1				; il se derobe : chute
	sta el_base,x
	bne dp_frame
dp_set
	lda dk_g
	sta el_row,x
	lda #1
	sta el_dirty,x
dp_frame				; figure de course (animee par ElfStep)
	lda el_runf,x
	cmp el_frame,x
	beq dp_rts
	sta el_frame,x
dp_dirty
	lda #1
	sta el_dirty,x
dp_rts
	rts
dp_gone
	lda #0
	sta el_vis,x
	lda #1
	sta el_dirty,x
	rts

; RectOf : A = colonne (signee), Y = ligne (+40) -> partie visible du rectangle du lutin, en
; colonnes [r_c0, r_c1) et lignes [r_r0, r_r1) de l'ecran (r_r0 = r_r1 : rien de visible)
RectOf
	sta dk_col
	tax
	bpl ro_c0
	lda #0
ro_c0
	sta r_c0
	txa
	clc
	adc #ELF_WIDTH			; colonne + 9 (de 1 a 48)
	cmp #40
	bcc ro_c1
	lda #40
ro_c1
	sta r_c1
	tya				; ligne du haut - 40, au moins 0
	sec
	sbc #DECOR_TOP
	bcs ro_r0
	lda #0
ro_r0
	sta r_r0
	tya				; ligne du bas + 1 = ligne (+40) - 5, au plus 200
	sec
	sbc #DECOR_TOP-ELF_HEIGHT
	cmp #200
	bcc ro_r1
	lda #200
ro_r1
	sta r_r1
	rts

; DecorDraw (X = lutin) : dessine la figure, le decor de la copie la ou elle est vide
DecorDraw
	lda el_col,x
	ldy el_row,x
	jsr RectOf
	ldx el_i
	ldy el_frame,x			; source = figure + 9 * premiere ligne visible + premiere colonne
	lda DecorFrameLo,y
	sta D_SRC
	lda DecorFrameHi,y
	sta D_SRC+1
	lda r_c0			; premiere colonne visible de la figure = r_c0 - colonne
	sec
	sbc dk_col
	jsr DecorAdd
	lda r_r0			; premiere ligne visible de la figure = r_r0 + 40 - ligne
	clc
	adc #DECOR_TOP
	sec
	sbc el_row,x
	tax
	beq dd_k0
dd_k
	lda #ELF_WIDTH
	jsr DecorAdd
	dex
	bne dd_k
dd_k0
	lda r_c1			; largeur visible : dans les deux "cpy #" de la boucle
	sec
	sbc r_c0
	sta dd_w1+1
	sta dd_w2+1
	ldx r_r0			; X = ligne d'ecran
dd_line
	cpx r_r1
	bcs dd_done
	lda SnowLineLo,x		; D_SCR = ligne, colonne r_c0 ; D_CPY = le meme endroit dans la copie
	clc
	adc r_c0
	sta D_SCR
	sta D_CPY
	lda SnowLineHi,x
	adc #0
	sta D_SCR+1
	sec
	sbc #>($A000-IMAGE_BUF)
	sta D_CPY+1
	ldy #0
dd_byte
	lda (D_SRC),y
	cmp #$40
	beq dd_bg			; vide : le decor
	sta D_T
	lda (D_CPY),y			; un attribut du decor n'est jamais recouvert (sa couleur
	and #$40			; deborderait sur toute la suite de la ligne)
	beq dd_bg
	lda D_T
	sta (D_SCR),y
	iny
dd_w1
	cpy #9
	bcc dd_byte
	bcs dd_next
dd_bg
	lda (D_CPY),y
	sta (D_SCR),y
	iny
dd_w2
	cpy #9
	bcc dd_byte
dd_next
	lda D_SRC			; ligne suivante de la figure
	clc
	adc #ELF_WIDTH
	sta D_SRC
	bcc dd_src
	inc D_SRC+1
dd_src
	inx
	bne dd_line
dd_done
	rts

; D_SRC += A
DecorAdd
	clc
	adc D_SRC
	sta D_SRC
	bcc da_rts
	inc D_SRC+1
da_rts
	rts

; DecorErase (X = lutin) : reprend dans la copie la partie de l'ancien rectangle que le nouveau
; ne recouvre pas (tout l'ancien rectangle si le lutin a disparu)
DecorErase
	lda el_drawn,x
	bne de_go
	rts
de_go
	lda el_ocol,x			; ancien rectangle
	ldy el_orow,x
	jsr RectOf
	lda r_c0
	sta o_c0
	lda r_c1
	sta o_c1
	lda r_r0
	sta o_r0
	lda r_r1
	sta o_r1
	ldx el_i
	lda #0				; nouveau rectangle (vide si le lutin a disparu)
	sta n_r0
	sta n_r1
	lda el_vis,x
	beq de_lines
	lda el_col,x
	ldy el_row,x
	jsr RectOf
	lda r_c0
	sta n_c0
	lda r_c1
	sta n_c1
	lda r_r0
	sta n_r0
	lda r_r1
	sta n_r1
de_lines
	; 1. lignes de l'ancien rectangle hors du nouveau : en entier
	lda o_c0
	sta dk_a
	lda o_c1
	sta dk_b
	ldx o_r0			; X = ligne d'ecran
de_line
	cpx o_r1
	bcs de_strips
	cpx n_r0
	bcc de_full
	cpx n_r1
	bcc de_next			; ligne commune : voir 2.
de_full
	jsr DecorPtr
	jsr DecorSpan
de_next
	inx
	bne de_line
de_strips
	; 2. lignes communes : les colonnes de l'ancien a gauche ou a droite du nouveau
	;    (une bande verticale, en general d'une colonne : le lutin avance d'une colonne)
	lda o_r0			; lignes communes : [max(o_r0, n_r0), min(o_r1, n_r1))
	cmp n_r0
	bcs de_r0
	lda n_r0
de_r0
	sta dk_r0
	lda o_r1
	cmp n_r1
	bcc de_r1
	lda n_r1
de_r1
	sta dk_r1
	lda o_c0			; a gauche : [o_c0, n_c0)
	sta dk_a
	lda n_c0
	jsr DecorStrip
	lda n_c1			; a droite : [n_c1, o_c1)
	sta dk_a
	lda o_c1
	; (on continue dans DecorStrip)

; DecorStrip : colonnes [dk_a, A) des lignes [dk_r0, dk_r1) : copie -> ecran
DecorStrip
	cmp dk_a
	beq ds_none
	bcc ds_none
	sta dk_b
	ldx dk_r0
	cpx dk_r1
	bcs ds_none
	jsr DecorPtr			; debut de la premiere ligne
ds_line
	jsr DecorSpan
	lda D_SCR			; ligne suivante : +40 a l'ecran et dans la copie
	clc
	adc #40
	sta D_SCR
	sta D_CPY
	bcc ds_hi
	inc D_SCR+1
	inc D_CPY+1
ds_hi
	inx
	cpx dk_r1
	bcc ds_line
ds_none
	rts

; D_SCR / D_CPY : debut de la ligne X, a l'ecran et dans la copie
DecorPtr
	lda SnowLineLo,x
	sta D_SCR
	sta D_CPY
	lda SnowLineHi,x
	sta D_SCR+1
	sec
	sbc #>($A000-IMAGE_BUF)
	sta D_CPY+1
	rts

; colonnes [dk_a, dk_b) de la ligne : copie -> ecran
DecorSpan
	ldy dk_a
ds_loop
	cpy dk_b
	bcs ds_rts
	lda (D_CPY),y
	sta (D_SCR),y
	iny
	bne ds_loop
ds_rts
	rts