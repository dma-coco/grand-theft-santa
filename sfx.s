	.text
;
; Bruitages sur le canal C de l'AY (la musique utilise A et B), joues par l'IRQ 50 Hz.
; Le script (engine.s) ne touche jamais l'AY : il pose des demandes que SfxPlay applique a la
; frame suivante (une ecriture AY interrompue par l'IRQ melangerait les registres).
;
;   MusicOn = 0     : la musique s'arrete (canaux A et B muets)
;   SfxPsssh = 1    : souffle du lance-flammes ; 0 = il s'eteint ("...shhh")
;   SfxPloc = 1     : un pas dans la neige ("ploc"), aigu et grave en alternance
;
; Priorite sur le canal C : souffle > ploc.
;
; Psssh : bruit blanc. Attaque rapide, puis souffle aigu (periode de bruit 1-2) dont le volume
;         tremble ; a l'arret, le bruit devient plus grave (periode jusqu'a 12) en s'eteignant.
; Ploc  : un claquement de bruit tres court, puis une note qui descend vite (goutte qui tombe)
;         avec un volume qui chute : 6 frames.
;

#define PLOC_FRAMES	6		; duree d'un ploc

; Registre 7 du AY (mixer) : un bit a 0 = la source est ACTIVE.
;   bits 0-2 : ton des canaux A, B, C      bits 3-5 : bruit sur A, B, C
;   bit 6 : port I/O du AY en sortie (il pilote le clavier sur l'Oric : on le laisse a 1)
#define MIXER_MUSIC	%01111100	; tons A et B
#define MIXER_PSSSH	%01011100	; tons A et B + bruit C
#define MIXER_PLOC_HIT	%01011000	; tons A, B, C + bruit C (le "p")
#define MIXER_PLOC	%01111000	; tons A, B, C

_MusicOn	.byt 0			; le script la lance avec "musique on"
_SfxPsssh	.byt 0
_SfxPloc	.byt 0

psssh_vol	.byt 0			; volume courant du souffle (0 = eteint)
psssh_period	.byt 0
ploc_step	.byt 0			; 0 = pas de ploc en cours
ploc_side	.byt 0			; alterne pied gauche / pied droit
sfx_rnd		.byt $3B		; graine du generateur pseudo-aleatoire
sfx_mixer	.byt 0


;
; SfxPlay : appele par l'IRQ a chaque image. Un seul bruitage a la fois sur le canal C : on
; teste dans l'ordre de priorite et le premier actif gagne (les suivants sont ignores).
;
SfxPlay
	lda _MusicOn			; musique coupee : A et B muets
	bne sfx_music_ok
	ldx #8
	jsr AyWrite
	inx
	jsr AyWrite
sfx_music_ok

	lda sfx_rnd			; petit generateur pseudo-aleatoire (registre a decalage :
	asl				; si le bit sorti vaut 1, on inverse quelques bits)
	bcc sfx_rnd_ok
	eor #$1D
sfx_rnd_ok
	sta sfx_rnd

	; --- souffle du lance-flammes ---
	lda _SfxPsssh
	beq psssh_release
	lda psssh_vol			; attaque : +4 par frame jusqu'a 12
	cmp #12
	bcs psssh_flutter
	adc #4
	sta psssh_vol
	lda #1
	sta psssh_period
	jmp psssh_out
psssh_flutter
	lda sfx_rnd			; volume 11..14, periode 1..2 : le souffle vit
	and #3
	clc
	adc #11
	sta psssh_vol
	lda sfx_rnd
	lsr
	lsr
	and #1
	clc
	adc #1
	sta psssh_period
	jmp psssh_out
psssh_release
	lda psssh_vol
	beq ploc_play			; eteint : place aux pas
	dec psssh_vol			; "shhh" : plus grave en s'eteignant
	lda psssh_period
	cmp #12
	bcs psssh_out
	inc psssh_period
psssh_out
	lda psssh_period
	ldx #6				; periode du bruit
	jsr AyWrite
	lda #MIXER_PSSSH
	ldx #7
	jsr AyWrite
	lda psssh_vol
	ldx #10				; volume C
	jsr AyWrite
	lda #0
	sta _SfxPloc			; pas de ploc pendant le souffle
	sta ploc_step
	rts

	; --- pas dans la neige ---
ploc_play
	lda _SfxPloc
	beq ploc_run
	lda #0
	sta _SfxPloc
	lda #1
	sta ploc_step
	lda ploc_side
	eor #1
	sta ploc_side
ploc_run
	ldx ploc_step
	bne ploc_go
	lda #MIXER_MUSIC		; rien en cours : canal C muet
	ldx #7
	jsr AyWrite
	lda #0
	ldx #10
	jsr AyWrite
	rts
ploc_go
	lda #MIXER_PLOC
	cpx #1
	bne ploc_mix
	lda #3				; le "p" : bruit tres aigu sur la premiere frame
	ldx #6
	jsr AyWrite
	lda #MIXER_PLOC_HIT
ploc_mix
	ldx #7
	jsr AyWrite
	lda ploc_step			; index = pas - 1 (+ PLOC_FRAMES pour l'autre pied)
	clc
	adc #$FF
	ldy ploc_side
	beq ploc_left
	clc
	adc #PLOC_FRAMES
ploc_left
	tay
	lda PlocPeriodLo,y		; la note descend
	ldx #4
	jsr AyWrite
	lda PlocPeriodHi,y
	ldx #5
	jsr AyWrite
	lda PlocVolume,y
	ldx #10
	jsr AyWrite
	inc ploc_step
	lda ploc_step
	cmp #PLOC_FRAMES+1
	bcc ploc_done
	lda #0
	sta ploc_step
ploc_done
	rts

; Periodes AY (frequence = 62500 / periode) : la goutte descend de ~310 Hz a ~90 Hz,
; l'autre pied un peu plus grave (~250 Hz a ~75 Hz).
PlocPeriodLo
	.byt <200,<280,<380,<480,<590,<700
	.byt <250,<350,<470,<590,<720,<840
PlocPeriodHi
	.byt >200,>280,>380,>480,>590,>700
	.byt >250,>350,>470,>590,>720,>840
PlocVolume
	.byt 14,13,11,8,5,2
	.byt 14,13,11,8,5,2
