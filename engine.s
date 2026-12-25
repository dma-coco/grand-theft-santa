	.text
;
; Interpreteur du script de la demo (demo.txt -> datas\script.s par tools\gen_script.py).
;
; Le script est une suite de commandes : un code puis ses parametres (voir OP dans
; tools\gen_script.py). A chaque image, ScriptFrame fait avancer la commande en cours
; (attente, lettre qui monte, marche, fonte, bulle, effet d'ecran...) ; quand elle est finie,
; il lit la suivante. Les commandes instantanees (musique, son, chargement d'image...)
; s'enchainent dans la meme image.
;
; Les routines appelees prennent leurs parametres comme des fonctions C (2 octets chacun
; en (sp),0 / 2 / 4 / 6) : CallC fait pointer sp sur le bloc cc_args le temps de l'appel.
;
; Equivalent C complet et commente de ce fichier, avec un schema : doc\gestionnaire_script.c
;
; Les deux tables de sauts :
;   FetchTable[code] : lit les parametres de la commande et la demarre. Une commande
;                      instantanee laisse sc_busy a 0 : la suivante est lue dans la meme image.
;   RunTable[code]   : appele a chaque image tant que sc_busy = 1 ; remet sc_busy a 0 a la fin.
; Saut par table sur 6502 : on empile l'adresse - 1 de la routine puis "rts" la depile et y
; saute (rts ajoute 1 a l'adresse depilee). C'est le "switch" de l'assembleur.
;


#define LETTER_START_Y	198		; la lettre sort du sol (ligne 197)
#define LETTER_FINAL_Y	173		; ...et monte jusqu'a la ligne 173 (bas des lettres en 197)
#define LETTER_PITCH	4		; 4 octets (24 pixels) entre deux lettres
#define MELT_TOP	153		; la fonte prend aussi la neige posee sur les lettres
#define MELT_LAST	197		; derniere ligne qui fond
#define MELT_PER_FRAME	6		; colonnes qui descendent d'une ligne a chaque image
#define TYPE_FRAMES	3		; bulles : un caractere toutes les 3 images

; codes des commandes (meme ordre que OP dans tools\gen_script.py)
#define OP_FIN		0
#define OP_SHOW		9
#define OP_FADEOUT	11
#define OP_MERE		18
#define OP_MERE_WALK	19
#define OP_MERE_HIDE	20
#define OP_SANTA_WALK	16
#define OP_MELT		14
#define OP_SANTA	15

; Les figures du Pere Noel (datas\santa_data.s) et celles de la Mere Noel (datas\mere_data.s),
; compressees, sont decompressees chacune a son tour dans la
; copie de l'image (IMAGE_BUF) a la premiere commande qui les dessine ; "charger" les ecrase.
; tools\gen_script.py verifie que le script n'a plus besoin de l'image a ce moment-la.
; Les lutins (datas\lutins.s, _LutinsData) prennent aussi cette place, a la premiere commande
; lutin / lutin_course / lutin_saut.
; Les lettres NOEL 2026 et les logos (l'intro, _IntroData) aussi, a la premiere commande lettre / logo.
#define OP_ELF		28
#define OP_ELF_JUMP	30
#define OP_ELF_FALL	37
#define OP_LETTER	13
#define OP_LOGO		33
actors_ok	.byt 0			; dans la copie de l'image : 1 = Pere Noel, 2 = lutins, 3 = intro, 4 = Mere Noel

sc_op		.byt 0			; commande en cours
sc_busy		.byt 0			; 1 tant qu'elle n'est pas finie
sc_p1		.byt 0			; ses parametres
sc_p2		.byt 0
sc_p3		.byt 0
sc_w16		.byt 0,0		; attente (images)
sc_snow		.byt 0			; 1 = la neige tombe
sc_step		.byt 0			; etape interne de la commande (fondu, bulle, affichage...)
sc_n		.byt 0			; compteur de boucle dans une image
sc_ret		.byt 0			; 1 si la commande a gere la neige elle-meme

lt_glyph	.byt 0			; lettre qui monte : numero de la lettre
lt_col		.byt 0			; colonne d'octet
lt_top		.byt 0			; ligne du haut actuelle
lt_step		.byt 0			; lignes montees a cette image

mt_letter	.byt 0			; fonte : lettre en cours (0 .. nombre - 1)
mt_base		.byt 0			; sa premiere colonne d'octet
mt_cols		.byt 0			; ses colonnes (4, ou 5 pour la derniere avec l'attribut de fin)
mt_rnd		.byt 1			; generateur pseudo-aleatoire
mt_k		.byt 0			; colonne tiree
mt_tries	.byt 0			; colonnes essayees
mt_top		.byt 0,0,0,0,0		; haut actuel de chaque colonne qui fond

ac_who		.byt 0			; 0 = Pere Noel, 1 = Mere Noel (index des tables ac_xxx)
ac_col		.byt 0,0		; colonne de chacun
ac_frame	.byt 0,0		; figure affichee
ac_phase	.byt 0,0		; phase de marche (0, 1, 2)

cc_args		.byt 0,0,0,0,0,0,0,0	; parametres pour CallC

; texte defilant (defilement) sur les 2 dernieres lignes de texte, en double hauteur
#define TEXT_LINES	$BF68		; les 3 lignes de texte sous l'image HIRES (lignes 25, 26, 27)
scr_on		.byt 0			; 1 = un texte defile
scr_speed	.byt 0			; images par caractere
scr_count	.byt 0			; compte a rebours avant le decalage suivant
scr_ink		.byt 0			; attribut d'encre du texte
scr_start	.byt 0,0		; debut du texte (pour reboucler)
scr_nb		.byt 0			; bits encore a lire dans scr_buf
scr_buf		.byt 0			; octet du texte en cours de lecture (bits de poids fort d'abord)
scr_sym		.byt 0			; code en cours de lecture
scr_cnt		.byt 0,0		; caracteres lus depuis le debut du texte (attendre_defilement)
cc_sp		.byt 0,0		; CallC : pointeur de pile C sauvegarde


;
; void ScriptFrame(void) : une image du script
;
_ScriptFrame
	jsr ScrollStep			; le texte defilant avance tout seul, en plus du script
	jsr ElfStep			; les lutins aussi
	jsr SmokeStep			; et la fumee de la cigarette (fumee.s)
sf_fetch
	lda sc_busy
	bne sf_run
	jsr Fetch
	jmp sf_fetch
sf_run
	lda #0
	sta sc_ret
	jsr Run
	lda sc_ret			; la commande n'a pas touche a la neige : elle tombe normalement
	ora _ElfSnow			; (ni les lutins)
	bne sf_done
	lda sc_snow
	beq sf_done
	jsr _SnowUpdate
sf_done
	rts

Run
	lda sc_op
	asl
	tax
	lda RunTable+1,x
	pha
	lda RunTable,x
	pha
	rts				; saute a la routine de la commande (adresse - 1 empilee)


; --- Texte defilant ---

; une image : tous les scr_speed images, les 2 lignes avancent d'un caractere
ScrollStep
	lda scr_on
	beq ss_rts
	dec scr_count
	bne ss_rts
	lda scr_speed
	sta scr_count
	ldx #2				; colonnes 2..38 <- 3..39
ss_shift
	lda TEXT_LINES+41,x
	sta TEXT_LINES+40,x
	sta TEXT_LINES+80,x
	inx
	cpx #39
	bne ss_shift
	jsr ScrGet			; caractere suivant (0 : fin, on recommence le texte)
	bne ss_put
	jsr ScrRewind
	jsr ScrGet
ss_put
	sta TEXT_LINES+79
	sta TEXT_LINES+119
	inc scr_cnt
	bne ss_rts
	inc scr_cnt+1
ss_rts
	rts

; Les textes defilants sont codes sur 5 bits par caractere (tools\gen_script.py) :
;   0 = fin du texte, 1..30 = ScrollAlpha[code - 1] (les 30 caracteres les plus frequents),
;   31 = le caractere suit en clair, sur 7 bits.
; Un texte de 800 caracteres prend ainsi ~500 octets au lieu de 800.

; revient au debut du texte en cours
ScrRewind
	lda scr_start
	sta scr_rd+1
	lda scr_start+1
	sta scr_rd+2
	lda #0
	sta scr_nb			; aucun bit en reserve : le prochain octet sera lu
	sta scr_cnt
	sta scr_cnt+1
	rts

; A = caractere suivant du texte (0 = fin ; Z positionne)
ScrGet
	ldx #5
	jsr ScrBits
	beq sg_rts			; 0 : fin du texte
	cmp #31
	bne sg_alpha
	ldx #7				; 31 : caractere en clair
	jmp ScrBits
sg_alpha
	tay
	lda ScrollAlpha-1,y
sg_rts
	rts

; A = les X bits suivants du texte (bits de poids fort d'abord ; Z positionne)
ScrBits
	lda #0
	sta scr_sym
sb_bit
	dec scr_nb
	bpl sb_have
	lda #7				; octet epuise : on lit le suivant (8 bits, dont 1 tout de suite)
	sta scr_nb
scr_rd
	lda $1234
	sta scr_buf
	inc scr_rd+1
	bne sb_have
	inc scr_rd+2
sb_have
	asl scr_buf			; bit de poids fort de l'octet -> retenue -> code
	rol scr_sym
	dex
	bne sb_bit
	lda scr_sym
	rts



; --- Outils ---

; octet suivant du script dans A
GetByte
sc_rd
	lda $1234
	inc sc_rd+1
	bne gb_ok
	inc sc_rd+2
gb_ok
	rts

; appelle la routine d'adresse X (bas) / Y (haut) avec les parametres de cc_args
; Les routines "C" (SantaDraw, LetterDraw...) lisent leurs parametres en (sp),y : on fait
; croire que la pile C est cc_args, puis on remet le vrai sp au retour.
CallC
	stx cc_jsr+1
	sty cc_jsr+2
	lda sp
	sta cc_sp
	lda sp+1
	sta cc_sp+1
	lda #<cc_args
	sta sp
	lda #>cc_args
	sta sp+1
cc_jsr
	jsr $1234
	lda cc_sp
	sta sp
	lda cc_sp+1
	sta sp+1
	rts

; neige : on l'enleve avant de dessiner autre chose, on la remet apres
Hide
	lda sc_snow
	beq hd_rts
	jmp _SnowErase
hd_rts
	rts
Show
	lda #1
	sta sc_ret
	lda sc_snow
	beq hd_rts
	jmp _SnowMoveDraw

; l'ecran va etre entierement redessine : neige cachee, personnages oublies
ScreenBegin
	jsr Hide
	lda #0
	sta _SantaVisible
	sta _MereVisible
	jsr LogoForget
	jmp ElfForget
; L'ecran est entierement redessine. La premiere fois (premier afficher / fondu_entree du
; script), la demo etait encore en mode TEXTE, celui du chargement : HiresMode la passe en HIRES
; maintenant que l'image est en place (les fois suivantes, c'est sans effet).
ScreenEnd
	jsr _HiresMode
	lda #0
	sta sc_busy
	lda sc_snow
	beq hd_rts
	jmp _SnowInit

; decremente l'attente 16 bits ; Z = 1 quand elle arrive a 0
DecWait
	lda sc_w16
	bne dw_lo
	dec sc_w16+1
dw_lo
	dec sc_w16
	lda sc_w16
	ora sc_w16+1
	rts


; ===================== lecture d'une commande =====================

; Fetch : lit le code de la commande suivante dans sc_op.
; Avant tout, les commandes qui dessinent des sprites s'assurent que leurs dessins sont
; decompresses dans IMAGE_BUF (EnsureSanta / EnsureElves / EnsureIntro / Mere), puis on saute a la
; routine f_xxx de la commande (FetchTable) qui lit ses parametres.
Fetch
	jsr GetByte
	sta sc_op
	cmp #OP_MELT			; fondre : les figures servent si le Pere Noel est la
	bne fe_actor
	lda _SantaVisible
	beq fe_go
	bne fe_load
fe_actor
	cmp #OP_SANTA			; santa, santa_marche, mere, mere_marche : on les dessine
	beq fe_load
	cmp #OP_SANTA_WALK
	beq fe_load
	cmp #OP_MERE
	beq fe_mere
	cmp #OP_MERE_WALK
	beq fe_mere
	cmp #OP_LETTER			; lettre, logo : l'intro
	beq fe_intro
	cmp #OP_LOGO
	beq fe_intro
	cmp #OP_ELF_FALL		; lutin_chute : figures en DECOR_FRAMES, la copie de l'image reste
	beq fe_decor
	cmp #OP_ELF			; lutin, lutin_course, lutin_saut
	bcc fe_go
	cmp #OP_ELF_JUMP+1
	bcs fe_go
	jsr EnsureElves
	jmp fe_go
fe_decor
	jsr EnsureDecorElves
	jmp fe_go
fe_intro
	jsr EnsureIntro
	jmp fe_go
fe_mere
	lda #4				; la Mere Noel
	jsr EnsureBlob
	jmp fe_go
fe_load
	jsr EnsureSanta
fe_go
	lda sc_op
	asl
	tax
	lda FetchTable+1,x
	pha
	lda FetchTable,x
	pha
	rts

FetchTable
	.word f_fin-1, f_wait-1, f_music-1, f_psssh-1, f_ploc-1, f_snow-1, f_load-1, f_ink-1
	.word f_ground-1, f_gen-1, f_gen-1, f_fade-1, f_fade-1, f_gen-1, f_gen-1, f_gen-1
	.word f_gen-1, f_busy-1, f_gen-1, f_gen-1, f_busy-1, f_bubble-1, f_song-1, f_paper-1
	.word f_scroll-1, f_smoke-1, r_none-1, r_none-1, ElfPlace-1, ElfRun-1, ElfJump-1, ElfHide-1
	.word f_font-1, LogoShow-1, LogoHide-1, f_sun-1, f_waitsc-1, ElfFall-1, f_mstop-1

f_fin
f_busy
	lda #1
	sta sc_busy
	rts
f_wait
	jsr GetByte
	sta sc_w16
	jsr GetByte
	sta sc_w16+1
	jmp f_busy
f_music
	jsr GetByte
	sta _MusicOn
	rts
f_mstop					; musique fin : la musique s'arrete a la fin de la prochaine note
	lda #1				; longue (music.s), et le script attend ce moment
	sta _MusicStop
	jmp f_busy
f_song					; musique <morceau> : l'IRQ le demarre a l'image suivante
	jsr GetByte
	sta _MusicRequest
	lda #1
	sta _MusicOn
	rts
f_paper					; paper <couleur> : les 3 lignes de texte sous l'image
	jsr GetByte
	ora #$10			; attribut "papier"
	ldx #119
fp_loop
	sta TEXT_LINES,x
	dex
	bpl fp_loop
	rts
f_scroll				; defilement <texte> <vitesse> <encre> / defilement off
	jsr GetByte
	sta sc_p1
	jsr GetByte
	sta scr_speed
	jsr GetByte
	sta scr_ink
	lda sc_p1
	cmp #255
	bne fsc_on
	lda #0				; off : les deux lignes redeviennent vides
	sta scr_on
	lda #$10
	ldx #79
fsc_clear
	sta TEXT_LINES+40,x
	dex
	bpl fsc_clear
	rts
fsc_on
	tax
	lda _ScrollTextLo,x
	sta scr_start
	lda _ScrollTextHi,x
	sta scr_start+1
	jsr ScrRewind
	ldx #39				; lignes 26 et 27 : double hauteur, encre, puis des espaces
fsc_fill
	lda #32
	sta TEXT_LINES+40,x
	sta TEXT_LINES+80,x
	dex
	bne fsc_fill
	lda #$0A			; attribut : jeu standard, double hauteur
	sta TEXT_LINES+40
	sta TEXT_LINES+80
	lda scr_ink			; attribut : encre
	sta TEXT_LINES+41
	sta TEXT_LINES+81
	lda #1
	sta scr_count
	sta scr_on
	rts
f_psssh
	jsr GetByte
	sta _SfxPsssh
	rts
f_ploc
	lda #1
	sta _SfxPloc
	rts
f_sun					; coucher_soleil <ligne de depart> <vitesse> <bas de l'eau>
	jsr GetByte
	sta sc_p1			; ligne traitee (puis 2 lignes plus haut, etc.)
	jsr GetByte
	sta sc_p2			; images par ligne
	jsr GetByte
	sta sc_w16+1			; derniere ligne de l'eau (0 : pas d'eau)
	ldx sc_p1			; l'eau commence deux lignes sous le depart
	inx
	inx
	stx sc_w16
	lda #1
	sta sc_step
	jmp f_busy
f_waitsc				; attendre_defilement <caracteres lus (16 bits)>
	jsr GetByte
	sta sc_w16
	jsr GetByte
	sta sc_w16+1
	jmp f_busy
f_font					; police <numero> (255 = celle de la ROM)
	jsr GetByte
	jmp FontSelect
f_snow
	jsr GetByte
	beq fs_off
	lda sc_snow
	bne fs_on
	jsr _SnowInit
fs_on
	lda #1
	sta sc_snow
	rts
fs_off
	lda sc_snow
	beq fs_off2
	jsr _SnowErase
fs_off2
	lda #0
	sta sc_snow
	rts
; met les figures du Pere Noel dans la copie de l'image, si elles n'y sont pas deja.
; Le Pere et la Mere Noel ont chacun leur bloc (4 = la Mere Noel) : un seul est la, celui de
; celui qui bouge ; l'autre reste dessine a l'ecran, immobile (gen_script le verifie).
EnsureSanta
	lda #1
	bne EnsureBlob
; idem pour les lutins
EnsureElves
	lda #2
	bne EnsureBlob
; idem pour l'intro (lettres et logos)
EnsureIntro
	lda #3
; A = bloc voulu dans la copie de l'image (1 a 4) : on le decompresse s'il n'y est pas deja
EnsureBlob
	cmp actors_ok
	beq ea_rts
	sta actors_ok
	tax
	lda BlobLo-1,x
	sta cc_args+2
	lda BlobHi-1,x
	sta cc_args+3
	lda #<IMAGE_BUF
	sta cc_args
	lda #>IMAGE_BUF
	sta cc_args+1
	ldx #<_Unpack
	ldy #>_Unpack
	jmp CallC
ea_rts
	rts
; Lutins sur decor (lutin_chute) : leurs 7 figures (RUN 1-6, JUMP 1 : le debut des lutins
; compresses) vont en DECOR_FRAMES (a la place de fond_mere compresse, qui ne
; servira plus) : la copie de l'image reste intacte, elle sert a redessiner le decor derriere eux.
decor_ok	.byt 0			; 1 : les figures sont deja en DECOR_FRAMES
EnsureDecorElves
	lda decor_ok
	bne ea_rts
	lda #1
	sta decor_ok
	lda #<DECOR_FRAMES
	sta cc_args
	lda #>DECOR_FRAMES
	sta cc_args+1
	lda #<_LutinsData
	sta cc_args+2
	lda #>_LutinsData
	sta cc_args+3
	lda #<(7*315)			; 7 figures de 9 x 35 octets
	sta cc_args+4
	lda #>(7*315)
	sta cc_args+5
	ldx #<_UnpackPart
	ldy #>_UnpackPart
	jmp CallC

BlobLo	.byt <_SantaData, <_LutinsData, <_IntroData, <_MereData
BlobHi	.byt >_SantaData, >_LutinsData, >_IntroData, >_MereData

f_load
	lda #0				; la copie de l'image va remplacer les figures
	sta actors_ok
	jsr GetByte			; numero de l'image (255 : charger noir, une image vide)
	cmp #255
	beq fl_black
	asl
	tax
	lda #<IMAGE_BUF
	sta cc_args
	lda #>IMAGE_BUF
	sta cc_args+1
	lda _ScriptImages,x
	sta cc_args+2
	lda _ScriptImages+1,x
	sta cc_args+3
	ldx #<_Unpack
	ldy #>_Unpack
	jsr CallC
	jmp _SnowGroundClear
fl_black				; copie de l'image toute vide ($40), de la fin vers le debut
	lda #>(IMAGE_BUF+$1F00)		; derniere page : $9700-$973F seulement (RESET_BUF est en $9740)
	sta fb_dst+2
	lda #$40
	ldx #32
	ldy #$3F
fb_dst
	sta IMAGE_BUF,y
	dey
	cpy #$FF			; (pages suivantes : 256 octets, de $FF a 0)
	bne fb_dst
	dec fb_dst+2
	dex
	bne fb_dst
	jmp _SnowGroundClear
f_ink
	jsr GetByte
	sta cc_args
	ldx #<_BufInk
	ldy #>_BufInk
	jmp CallC
f_ground				; sol <ligne> <hauteur> <encre (255 : aucune)>
	jsr GetByte
	sta cc_args
	jsr GetByte
	sta cc_args+2
	jsr GetByte
	sta cc_args+4
	ldx #<_BufGround
	ldy #>_BufGround
	jmp CallC
f_fade
	jsr GetByte
	sta sc_p2
	lda #0
	sta sc_step
	jmp f_busy
f_bubble
	jsr GetByte
	sta sc_p1
	jsr GetByte
	sta sc_w16
	jsr GetByte
	sta sc_w16+1
	lda #0
	sta sc_step
	jmp f_busy

	; commandes a 2 ou 3 parametres
f_gen
	jsr GetByte
	sta sc_p1
	jsr GetByte
	sta sc_p2
	lda sc_op
	cmp #OP_SANTA_WALK
	beq fg_p3
	cmp #OP_MERE_WALK
	bne fg_p3_ok
fg_p3
	jsr GetByte
	sta sc_p3
fg_p3_ok
	lda #0
	sta sc_step
	lda #1
	sta sc_busy
	lda sc_op
	cmp #13				; lettre
	beq fg_letter
	cmp #14				; fondre
	beq fg_melt
	cmp #15				; santa
	beq fg_actor
	cmp #OP_MERE
	beq fg_actor
	cmp #OP_SANTA_WALK
	beq fg_walk
	cmp #OP_MERE_WALK
	beq fg_walk
	rts				; afficher / cls
fg_letter
	lda sc_p1
	sta lt_glyph
	lda sc_p2
	sta lt_col
	lda #LETTER_START_Y
	sta lt_top
	rts
fg_melt
	lda #0
	sta mt_letter
	jmp MeltBegin
fg_actor
	jsr SetWho
	lda sc_p1
	sta ac_frame,x
	lda sc_p2
	sta ac_col,x
	lda #0
	sta ac_phase,x
	rts
fg_walk
	jsr SetWho
	lda sc_p2
	sta sc_w16
	rts

; ac_who (et X) = 1 pour les commandes de la Mere Noel
SetWho
	ldx #0
	lda sc_op
	cmp #OP_MERE
	bcc sw_done
	inx
sw_done
	stx ac_who
	rts


; ===================== une image de la commande en cours =====================

; Une routine r_xxx par code de commande (meme ordre que FetchTable) ; r_none pour les
; commandes instantanees, qui n'ont jamais sc_busy = 1. "fin" (r_fin, irq.s) garde sc_busy = 1 : le
; script est fige, et la touche ESC est lue a chaque image.
RunTable
	.word r_fin-1, r_wait-1, r_none-1, r_none-1, r_none-1, r_none-1, r_none-1, r_none-1
	.word r_none-1, r_screen-1, r_screen-1, r_fade-1, r_fade-1, r_letter-1, r_melt-1, r_actor-1
	.word r_walk-1, r_hide-1, r_actor-1, r_walk-1, r_hide-1, r_bubble-1, r_none-1, r_none-1
	.word r_none-1, r_none-1, r_none-1, r_none-1, r_none-1, r_none-1, r_none-1, r_none-1
	.word r_none-1, r_none-1, r_none-1, r_sun-1, r_waitsc-1, r_none-1, r_mstop-1

r_none
	rts

	; --- musique fin : on attend que la musique se soit arretee ---
r_mstop
	lda _MusicOn
	bne rms_rts
	sta sc_busy
rms_rts
	rts

	; --- coucher de soleil : une ligne sur deux, a partir de l'horizon (la ligne de depart) ---
	; vers le haut, le ciel : une ligne toutes les sc_p2 images ; en meme temps vers le bas, l'eau
	; (sc_w16 = ligne suivante, sc_w16+1 = derniere) : quatre fois moins vite, il y a moins de lignes.
	; tools\gen_fond_mere.py a prepare l'image pour la regle de SunLine.
r_sun
	dec sc_step
	bne su_rts
	lda sc_p2
	sta sc_step
	ldx sc_p1			; le ciel
	jsr SunLine
	lda sc_p1
	and #6				; l'eau : un pas sur quatre
	bne su_up
	ldx sc_w16
	cpx sc_w16+1
	beq su_water
	bcs su_up			; toute l'eau est faite
su_water
	jsr SunLine
	inc sc_w16
	inc sc_w16
su_up
	lda sc_p1			; deux lignes plus haut ; fini quand on passe au-dessus de la ligne 0
	sec
	sbc #2
	sta sc_p1
	bcs su_rts
	lda #0
	sta sc_busy
su_rts
	rts

; Ligne X de l'ecran : chaque attribut d'encre ou de papier qui affiche du jaune ou du magenta passe
; au rouge, du cyan au bleu. Couleur affichee = celle de l'attribut, ou 7 - elle si son bit 7 (video
; inverse) est a 1. SunDelta = ancienne couleur EOR nouvelle : la meme valeur dans les deux cas.
#define SUN_PTR	$56			; pointeur en page zero (celui d'Unpack, jamais en meme temps)
SunLine
	stx sl_row+1
	lda SnowLineLo,x
	sta SUN_PTR
	lda SnowLineHi,x
	sta SUN_PTR+1
	ldy #39
sl_loop
	lda (SUN_PTR),y
	and #$48			; pixels (bit 6), ou attribut qui n'est pas une couleur (bit 3)
	bne sl_next
	lda (SUN_PTR),y
	bpl sl_color
	eor #7
sl_color
	and #7
	tax
	lda SunDelta,x
	eor (SUN_PTR),y
	sta (SUN_PTR),y
sl_next
	dey
	bpl sl_loop
	; Quelques octets ne suivent pas la regle (l'encre cyan inverse, qui dessine du rouge, par
	; exemple) : SUN_FIX donne leur ligne, leur colonne et leur valeur finale
	ldx #SUN_FIXES-1
sl_fix
	lda SUN_FIX,x
sl_row
	cmp #0				; (numero de la ligne, pose a l'entree)
	bne sl_nofix
	ldy SUN_FIX+SUN_FIXES,x
	lda SUN_FIX+SUN_FIXES*2,x
	sta (SUN_PTR),y
sl_nofix
	dex
	bpl sl_fix
	rts
SunDelta	.byt 0,0,0,2,0,4,2,0	; jaune -> rouge, magenta -> rouge, cyan -> bleu

	; --- attendre_defilement : jusqu'a ce que le texte defilant ait lu sc_w16 caracteres ---
r_waitsc
	lda scr_on
	beq rws_done
	lda scr_cnt+1
	cmp sc_w16+1
	bcc rws_rts
	bne rws_done
	lda scr_cnt
	cmp sc_w16
	bcc rws_rts
rws_done
	lda #0
	sta sc_busy
rws_rts
	rts

r_wait
	jsr DecWait
	bne rw_rts
	lda #0
	sta sc_busy
rw_rts
	rts

	; --- lettre qui monte : 3 lignes par image, puis 2, puis 1 a l'approche ---
r_letter
	lda lt_top
	ldx #3
	cmp #LETTER_FINAL_Y+21
	bcs rl_step
	ldx #2
	cmp #LETTER_FINAL_Y+9
	bcs rl_step
	ldx #1
rl_step
	stx lt_step
	sec				; pas plus bas que la position finale
	sbc #LETTER_FINAL_Y
	cmp lt_step
	bcs rl_ok
	sta lt_step
rl_ok
	lda lt_top
	sec
	sbc lt_step
	sta lt_top
	jsr Hide
	lda lt_glyph
	sta cc_args
	lda lt_col
	sta cc_args+2
	lda lt_top
	sta cc_args+4
	lda lt_step
	sta cc_args+6
	ldx #<_LetterDraw
	ldy #>_LetterDraw
	jsr CallC
	lda lt_top
	cmp #LETTER_FINAL_Y
	bne rl_show
	ldx #<_LetterLand		; posee : la neige s'y accumule maintenant
	ldy #>_LetterLand
	jsr CallC
	lda #0
	sta sc_busy
rl_show
	jmp Show

	; --- fonte d'un groupe de lettres ---
r_melt
	jsr Hide
	jsr MeltFrame
	beq rm_show
	inc mt_letter			; lettre fondue : la suivante, ou fini
	lda mt_letter
	cmp sc_p2
	bcs rm_end
	jsr MeltBegin
	jmp rm_show
rm_end
	lda #0
	sta sc_busy
rm_show
	jmp Show

; prepare la lettre mt_letter : colonne d'attribut + 3 colonnes de pixels
; (+ l'attribut de fin pour la derniere lettre)
MeltBegin
	lda mt_letter
	asl
	asl
	clc
	adc sc_p1
	sta mt_base
	sta cc_args
	ldx #4
	lda mt_letter
	clc
	adc #1
	cmp sc_p2
	bne mb_cols
	inx
mb_cols
	stx mt_cols
	lda #MELT_TOP
	dex
mb_tops
	sta mt_top,x
	dex
	bpl mb_tops
	lda mt_base
	clc
	adc mt_cols
	sec
	sbc #1
	sta cc_args+2
	ldx #<_SnowGroundReset		; la neige retombe jusqu'au sol sur la lettre
	ldy #>_SnowGroundReset
	jmp CallC

; une image de fonte : A = 1 (Z = 0) quand la lettre a entierement fondu
MeltFrame
	lda #MELT_PER_FRAME
	sta sc_n
mf_loop
	lda mt_rnd			; rnd = rnd * 5 + 17
	asl
	asl
	clc
	adc mt_rnd
	clc
	adc #17
	sta mt_rnd
	lsr				; colonne au hasard : (rnd / 16) modulo mt_cols
	lsr
	lsr
	lsr
mf_mod
	cmp mt_cols
	bcc mf_mod_ok
	sbc mt_cols
	jmp mf_mod
mf_mod_ok
	sta mt_k
	lda #0
	sta mt_tries
mf_find
	ldx mt_k			; colonne deja fondue : on prend la suivante
	lda mt_top,x
	cmp #MELT_LAST+1
	bcc mf_found
	inc mt_k
	lda mt_k
	cmp mt_cols
	bne mf_next
	lda #0
	sta mt_k
mf_next
	inc mt_tries
	lda mt_tries
	cmp mt_cols
	bne mf_find
	lda #1				; toutes fondues
	rts
mf_found
	lda mt_base
	clc
	adc mt_k
	sta cc_args
	lda mt_top,x
	sta cc_args+2
	inc mt_top,x
	ldx #<_MeltColumn
	ldy #>_MeltColumn
	jsr CallC
	dec sc_n
	bne mf_loop
	lda #0
	rts

	; --- personnages ---
r_actor
	jsr ActorDraw
	lda #0
	sta sc_busy
	rts

r_hide
	jsr SetWho
	jsr Hide
	lda ac_who
	bne rh_mere
	jsr _SantaErase
	jmp rh_done
rh_mere
	jsr _MereErase
rh_done
	lda #0
	sta sc_busy
	jmp Show

ActorDraw
	jsr Hide
	ldx ac_who
	lda ac_frame,x
	sta cc_args
	lda ac_col,x
	sta cc_args+2
	txa
	bne ad_mere
	jsr _SantaErase
	ldx #<_SantaDraw
	ldy #>_SantaDraw
	jsr CallC
	jmp Show
ad_mere
	jsr _MereErase
	ldx #<_MereDraw
	ldy #>_MereDraw
	jsr CallC
	jmp Show

r_walk
	ldx ac_who
	lda ac_col,x
	cmp sc_p1
	bne rk_go
	lda #0				; deja arrive
	sta sc_busy
	rts
rk_go
	dec sc_w16
	bne rk_rts
	lda sc_p2
	sta sc_w16
	lda ac_col,x			; un pas vers la colonne d'arrivee
	cmp sc_p1
	bcs rk_left
	inc ac_col,x
	jmp rk_phase
rk_left
	dec ac_col,x
rk_phase
	inc ac_phase,x			; figures 1, 2, 3, 1...
	lda ac_phase,x
	cmp #3
	bne rk_frame
	lda #0
	sta ac_phase,x
rk_frame
	sta ac_frame,x
	lda ac_col,x
	cmp sc_p1
	bne rk_ploc
	lda #0				; arrive : pieds joints
	sta ac_frame,x
	sta sc_busy
rk_ploc
	lda sc_p3
	beq rk_draw
	lda #1
	sta _SfxPloc
rk_draw
	jmp ActorDraw
rk_rts
	rts

	; --- bulle : ouverture, un caractere toutes les TYPE_FRAMES images, lecture, effacement ---
r_bubble
	lda sc_step
	bne rb_typing
	jsr Hide
	lda sc_p1
	sta cc_args
	ldx #<_BubbleOpen
	ldy #>_BubbleOpen
	jsr CallC
	lda #1
	sta sc_step
	lda #TYPE_FRAMES
	sta sc_p2
	jmp Show
rb_typing
	cmp #1
	bne rb_reading
	lda _BubbleDone
	beq rb_type
	lda #2				; tout est ecrit : temps de lecture
	sta sc_step
	rts
rb_type
	dec sc_p2
	bne rb_rts
	lda #TYPE_FRAMES
	sta sc_p2
	jsr Hide
	jsr _BubbleType
	jmp Show
rb_reading
	jsr DecWait
	bne rb_rts
	jsr Hide
	jsr _BubbleClose
	lda #0
	sta sc_busy
	jmp Show
rb_rts
	rts

	; --- afficher / cls : sc_p2 etapes par image ---
r_screen
	lda #1
	sta sc_ret
	lda sc_step
	bne rs_go
	jsr ScreenBegin
rs_go
	lda #0
	sta sc_n
rs_loop
	lda sc_p1
	sta cc_args
	lda sc_step
	sta cc_args+2
	ldx #0
	lda sc_op
	cmp #OP_SHOW
	bne rs_src
	inx
rs_src
	stx cc_args+4
	ldx #<_ScrStep
	ldy #>_ScrStep
	jsr CallC
	inc sc_step
	lda sc_step
	cmp _ScrSteps
	bcc rs_more
	jmp ScreenEnd
rs_more
	inc sc_n
	lda sc_n
	cmp sc_p2
	bcc rs_loop
	rts

	; --- fondus : 4 niveaux, sc_p2 images de pause entre deux ---
r_fade
	lda #1
	sta sc_ret
	lda sc_step
	bne rf_wait
	jsr ScreenBegin
	lda #1
	sta sc_w16
rf_wait
	dec sc_w16
	bne rf_rts
	lda sc_p2
	clc
	adc #1
	sta sc_w16
	inc sc_step			; niveaux 3, 2, 1, 0 (sortie) ou 1, 2, 3, 4 (entree)
	lda sc_op
	cmp #OP_FADEOUT
	bne rf_in
	lda #4
	sec
	sbc sc_step
	sta cc_args
	lda #0
	beq rf_call
rf_in
	lda sc_step
	sta cc_args
	lda #1
rf_call
	sta cc_args+2
	ldx #<_FxLevel
	ldy #>_FxLevel
	jsr CallC
	lda sc_step
	cmp #4
	bne rf_rts
	lda sc_op
	cmp #OP_FADEOUT
	bne rf_end
	lda #0				; fondu de sortie : tout est noir, neige comprise
	sta sc_snow
rf_end
	jmp ScreenEnd
rf_rts
	rts
