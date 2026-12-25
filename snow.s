	.text
;
; Neige qui tombe sur l'ecran HIRES et s'accumule
;
; Chaque flocon fait 2x2 pixels et est dessine en XOR : on l'efface en le redessinant.
; On ne touche jamais un octet d'attribut (bit 6 a 0) pour ne pas abimer les couleurs de l'image.
; SnowGround[x] donne la ligne du sol pour chaque colonne de pixels : un flocon qui l'atteint
; reste colle (il n'est plus efface), le sol remonte d'autant, et un nouveau flocon part du haut.
; Tables et etat initial : snow_tables.s (genere par tools\gen_snow_tables.ps1)
;
; Rappel sur l'ecran HIRES de l'Oric (utile pour tous les fichiers de la demo) :
;   - 200 lignes de 40 octets a partir de $A000 ; chaque octet couvre 6 pixels.
;   - bit 6 = 1 : octet de PIXELS, les bits 5..0 sont les 6 pixels (bit 5 = le plus a gauche).
;   - bit 6 = 0 : octet d'ATTRIBUT, affiche comme 6 pixels de papier ; il change la couleur
;     pour la suite de la ligne : 0-7 = encre, 16-23 = papier, 8-15 = mode du texte.
;   - bit 7 = 1 : video inverse de l'octet (couleurs complementaires).
;   - chaque ligne recommence en encre blanche sur papier noir.
;
; Coordonnees des flocons : SnowX en pixels (6..239), SnowY en lignes, avec une partie
; fractionnaire (SnowYFrac) pour des vitesses de chute inferieures a 1 ligne par image.
; SnowColTab[x] = octet de la ligne (x / 6), SnowMaskTab[x] = les 2 pixels du flocon dans cet octet.
;

#define SNOW_PILE_TOP	153		; la neige ne s'empile pas plus haut que cette ligne

snow_seed	.byt $5A		; graine du generateur pseudo-aleatoire
snow_visible	.byt 0			; 1 si SnowToggle a vraiment dessine quelque chose
snow_land_y	.byt 0			; ligne ou le flocon en cours se posera
snow_slide	.byt 0			; glissements encore permis pour ce flocon
snow_g3		.byt 0			; sol sous le flocon + 3 (seuil de glissement)
_SnowHideTop	.byt 255		; les flocons dont le haut est entre ces lignes ne sont pas
_SnowHideBottom	.byt 255		; dessines (ils passent derriere la bulle) ; 255 = rien de cache
_SnowHideCol	.byt 0			; ...et seulement entre ces colonnes d'octets
_SnowHideColEnd	.byt 39

#define SNOW_SLIDE_MAX	6		; nombre maxi de glissements par flocon


;
; void SnowGroundClear(void) : plus de tas de neige (nouvelle image) : le sol redevient plat
;
_SnowGroundClear
	ldx #240
	lda #198			; GROUND_Y (letters.s est assemble apres ce fichier)
sgc_loop
	sta SnowGround,x
	dex
	cpx #255
	bne sgc_loop
	rts

;
; void SnowInit(void) : dessine tous les flocons une premiere fois
;
_SnowInit
	ldx #SNOW_COUNT-1
snow_init_loop
	jsr SnowToggle
	dex
	bpl snow_init_loop
	rts


;
; void SnowUpdate(void) : efface, deplace et redessine chaque flocon (1 fois par frame)
;
_SnowUpdate
	ldx #SNOW_COUNT-1
snow_update_loop
	jsr SnowToggle
	jsr SnowMove
	jsr SnowToggle
	dex
	bpl snow_update_loop
	rts


;
; void SnowErase(void) + void SnowMoveDraw(void) : meme chose en deux temps,
; pour pouvoir dessiner autre chose (une lettre) pendant que les flocons sont effaces.
;
_SnowErase
	ldx #SNOW_COUNT-1
snow_erase_loop
	jsr SnowToggle
	dex
	bpl snow_erase_loop
	rts

_SnowMoveDraw
	ldx #SNOW_COUNT-1
snow_movedraw_loop
	jsr SnowMove
	jsr SnowToggle
	dex
	bpl snow_movedraw_loop
	rts


;
; Deplace le flocon X (deja efface). S'il touche le sol, il y est dessine pour de bon
; et un nouveau flocon le remplace en haut de l'ecran. X preserve.
;
SnowMove
	; --- balancement lateral ---
	lda SnowWobble,x
	clc
	adc #1
	and #63
	sta SnowWobble,x
	tay
	lda SnowX,x
	clc
	adc SnowDxTab,y
	cmp #240			; deborde a droite -> revient a gauche
	bcc snow_x_left
	lda #6
snow_x_left
	cmp #6				; deborde a gauche -> revient a droite
	bcs snow_x_ok
	lda #239
snow_x_ok
	sta SnowX,x

	; --- chute (position Y en 8.8 virgule fixe) ---
	clc
	lda SnowYFrac,x
	adc SnowSpeedFrac,x
	sta SnowYFrac,x
	lda SnowY,x
	adc SnowSpeedInt,x
	sta SnowY,x

	; --- sol sous le flocon ---
	ldy SnowX,x
	jsr SnowGroundAt
	sec
	sbc #2				; le flocon fait 2 lignes de haut
	sta snow_land_y
	lda SnowY,x
	cmp snow_land_y
	bcs snow_landing
	rts				; pas encore au sol
snow_landing

	; --- glissement : si un voisin (2 pixels a gauche ou a droite) est plus bas
	;     d'au moins 3 lignes, le flocon y glisse (jusqu'a SNOW_SLIDE_MAX fois) ---
	lda #SNOW_SLIDE_MAX
	sta snow_slide
snow_slide_loop
	ldy SnowX,x
	jsr SnowGroundAt
	clc
	adc #3
	sta snow_g3
	lda SnowX,x			; voisin de gauche
	sec
	sbc #2
	cmp #6
	bcc snow_try_right
	tay
	jsr SnowGroundAt
	cmp snow_g3
	bcs snow_slide_to
snow_try_right
	lda SnowX,x			; voisin de droite
	clc
	adc #2
	cmp #239
	bcs snow_slide_done
	tay
	jsr SnowGroundAt
	cmp snow_g3
	bcc snow_slide_done
snow_slide_to
	tya
	sta SnowX,x
	dec snow_slide
	bne snow_slide_loop
snow_slide_done
	ldy SnowX,x
	jsr SnowGroundAt
	sec
	sbc #2
	sta snow_land_y

	; --- atterrissage ---
	lda _SantaVisible		; sous le Pere Noel : le flocon disparait
	beq snow_no_santa		; (il se poserait sur le sprite, pas sur le decor)
	ldy SnowX,x
	lda SnowColTab,y
	sec
	sbc _SantaCol
	bcc snow_no_santa
	cmp santa_w
	bcc snow_respawn
snow_no_santa
	lda _MereVisible		; idem sous la Mere Noel
	beq snow_no_mere
	ldy SnowX,x
	lda SnowColTab,y
	sec
	sbc _MereCol
	bcc snow_no_mere
	cmp _mere_w
	bcc snow_respawn
snow_no_mere
	lda snow_land_y
	cmp #SNOW_PILE_TOP
	bcc snow_respawn		; tas trop haut : le flocon disparait
	sta SnowY,x
	jsr SnowToggle			; dessine le flocon pour de bon
	lda snow_visible
	beq snow_respawn		; tombe sur un attribut : rien n'a ete dessine
	ldy SnowX,x
	lda SnowY,x
	sta SnowGround,y		; le sol remonte
	sta SnowGround+1,y

snow_respawn
	lda #0
	sta SnowY,x
	sta SnowYFrac,x
	jsr SnowRandom			; nouveau X au hasard entre 6 et 239
	cmp #234
	bcc snow_new_x
	sbc #128
snow_new_x
	clc
	adc #6
	sta SnowX,x
snow_move_done
	rts


; A = sol sous un flocon en x = Y (le plus haut de ses 2 pixels). Y preserve.
SnowGroundAt
	lda SnowGround,y
	cmp SnowGround+1,y
	bcc snow_ground_done
	lda SnowGround+1,y
snow_ground_done
	rts


;
; Inverse (XOR) le flocon numero X a sa position courante. X preserve.
; snow_visible = 0 si la ligne du haut tombe sur un attribut (rien dessine).
; Les adresses sont ecrites directement dans les instructions (code auto-modifie).
;
SnowToggle
	lda SnowY,x			; derriere la bulle : on ne dessine rien
	cmp _SnowHideTop
	bcc st_draw
	cmp _SnowHideBottom
	bcs st_draw
	ldy SnowX,x
	lda SnowColTab,y
	cmp _SnowHideCol
	bcc st_draw
	cmp _SnowHideColEnd
	beq st_hide
	bcs st_draw
st_hide
	lda #0
	sta snow_visible
	rts
st_draw
	ldy SnowX,x
	lda SnowMaskTab,y
	sta st_mask1+1
	sta st_mask2+1
	lda SnowColTab,y
	ldy SnowY,x
	clc
	adc SnowLineLo,y
	sta st_test1+1
	sta st_eor1+1
	sta st_write1+1
	lda SnowLineHi,y
	adc #0
	sta st_test1+2
	sta st_eor1+2
	sta st_write1+2

	lda st_test1+1			; ligne suivante = +40 octets
	clc
	adc #40
	sta st_test2+1
	sta st_eor2+1
	sta st_write2+1
	lda st_test1+2
	adc #0
	sta st_test2+2
	sta st_eor2+2
	sta st_write2+2

	lda #0
	sta snow_visible
st_test1
	bit $1234			; V = bit 6 : octet de pixels ?
	bvc st_skip1
	inc snow_visible
st_mask1
	lda #$00
st_eor1
	eor $1234
st_write1
	sta $1234
st_skip1

st_test2
	bit $1234
	bvc st_skip2
st_mask2
	lda #$00
st_eor2
	eor $1234
st_write2
	sta $1234
st_skip2
	rts


; Generateur pseudo-aleatoire 8 bits (LFSR), resultat dans A
SnowRandom
	lda snow_seed
	asl
	bcc snow_rnd_done
	eor #$1D
snow_rnd_done
	sta snow_seed
	rts
