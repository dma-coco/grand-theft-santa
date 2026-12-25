	.text
;
; Decompresseur des images et des blocs de sprites (format de tools\pack.py).
; Remplace file_unpack de la bibliotheque OSDK : ~20 % de place en moins pour les donnees.
;
; Format (detail dans tools\pack.py) :
;   2 octets : taille decompressee
;   jetons :  bit 0 -> 1 octet en clair
;             bit 1 -> copie : gamma(h), 1 octet bas -> distance = (h-1)*256 + bas + 1,
;                              gamma(n) -> longueur n + 1 ; copie depuis "distance" octets plus tot
;   Les bits sont pris 8 par 8 dans des octets du flux (poids fort d'abord).
;   gamma(n) : k bits a 0, puis les k+1 bits de n.
;
; void Unpack(char *dest, char *src) : appele par CallC (engine.s), parametres en (sp),0 et (sp),2.
;
; Pour aller vite, les pointeurs sont en page zero, a la place qu'utilisait le C (tmp0 a tmp6 :
; la demo n'a plus de C, personne d'autre ne s'en sert). Y vaut 0 en dehors des copies.
;

#define UP_SRC	$56			; lecture des donnees compressees
#define UP_DST	$58			; ecriture
#define UP_CP	$5A			; source d'une copie
#define UP_BB	$5C			; bits de controle en reserve (suivis d'un 1 "sentinelle")
#define UP_END	$5E			; adresse de fin de l'ecriture
#define G_LO	$60			; resultat de UpGamma (16 bits)
#define G_HI	$61

up_part		.byt 0			; 1 : UnpackPart (arret avant la fin)

; void UnpackPart(char *dest, char *src, int taille) : seulement les <taille> premiers octets
_UnpackPart
	lda #1
	.byt $2C			; (bit $xxxx : saute le lda #0 qui suit)
_Unpack
	lda #0
	sta up_part
	ldy #0
	lda (sp),y			; destination
	sta UP_DST
	iny
	lda (sp),y
	sta UP_DST+1
	iny
	lda (sp),y			; source
	sta UP_SRC
	iny
	lda (sp),y
	sta UP_SRC+1
	ldy #0				; fin = destination + taille
	lda (UP_SRC),y
	clc
	adc UP_DST
	sta UP_END
	iny
	lda (UP_SRC),y
	adc UP_DST+1
	sta UP_END+1
	lda up_part			; UnpackPart : fin = destination + taille demandee
	beq up_full
	ldy #4
	lda (sp),y
	clc
	adc UP_DST
	sta UP_END
	iny
	lda (sp),y
	adc UP_DST+1
	sta UP_END+1
up_full
	lda UP_SRC			; les donnees commencent apres la taille
	clc
	adc #2
	sta UP_SRC
	bcc up_src_ok
	inc UP_SRC+1
up_src_ok
	lda #$80			; aucun bit en reserve : la sentinelle seule
	sta UP_BB
	ldy #0
up_loop
	lda UP_DST			; fini quand l'ecriture atteint la fin
	cmp UP_END
	bne up_token
	lda UP_DST+1
	cmp UP_END+1
	beq up_done
up_token
	asl UP_BB			; bit de controle
	bne up_bit
	jsr UpRefill
up_bit
	bcs up_match
	lda (UP_SRC),y			; --- litteral ---
	sta (UP_DST),y
	inc UP_SRC
	bne up_lit_src
	inc UP_SRC+1
up_lit_src
	inc UP_DST
	bne up_loop
	inc UP_DST+1
	jmp up_loop
up_done
	rts

up_match				; --- copie ---
	jsr UpGamma			; h
	ldx G_LO
	dex				; h - 1 = poids fort de (distance - 1)
	lda (UP_SRC),y			; poids faible de (distance - 1)
	inc UP_SRC
	bne up_m_src
	inc UP_SRC+1
up_m_src
	eor #$FF			; source de la copie = ecriture - distance
	clc				;                    = ecriture + not(distance - 1)
	adc UP_DST
	sta UP_CP
	txa
	eor #$FF
	adc UP_DST+1
	sta UP_CP+1
	jsr UpGamma			; n : on copie n + 1 octets
	inc G_LO
	bne up_len_ok
	inc G_HI
up_len_ok
	ldx G_HI			; d'abord les pages entieres (copie d'avant en arriere, octet par
	beq up_rest			; octet : elle peut relire ce qu'elle vient d'ecrire, c'est voulu)
up_page
	lda (UP_CP),y
	sta (UP_DST),y
	iny
	bne up_page
	inc UP_CP+1
	inc UP_DST+1
	dex
	bne up_page
up_rest
	ldx G_LO			; puis le reste
	beq up_loop
up_rest_loop
	lda (UP_CP),y
	sta (UP_DST),y
	iny
	dex
	bne up_rest_loop
	tya				; l'ecriture avance du reste
	clc
	adc UP_DST
	sta UP_DST
	bcc up_rest_ok
	inc UP_DST+1
up_rest_ok
	ldy #0
	jmp up_loop

; 8 nouveaux bits de controle : la sentinelle entre a droite, le premier bit sort dans la retenue
UpRefill
	lda (UP_SRC),y
	inc UP_SRC
	bne up_rf_ok
	inc UP_SRC+1
up_rf_ok
	sec
	rol
	sta UP_BB
	rts

; G_LO / G_HI = gamma(n) (X modifie, Y = 0)
UpGamma
	lda #1
	sta G_LO
	lda #0
	sta G_HI
	tax
ug_zero					; X = nombre de bits a 0...
	asl UP_BB
	bne ug_z_bit
	jsr UpRefill
ug_z_bit
	bcs ug_read
	inx
	bne ug_zero
ug_read					; ...puis X bits de plus
	dex
	bmi ug_rts
	asl UP_BB
	bne ug_r_bit
	jsr UpRefill
ug_r_bit
	rol G_LO
	rol G_HI
	jmp ug_read
ug_rts
	rts
