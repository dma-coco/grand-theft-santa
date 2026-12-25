	.text
;
; Lecteur de musique AY-3-8912, appele 50 fois par seconde par l'IRQ (canaux A et B ;
; le canal C est aux bruitages, voir sfx.s).
;
; Une partition est une suite de lignes de 3 octets : note canal A, note canal B, duree (images)
;   note N_xx (0)    : le canal continue sa note (pas de nouvelle attaque)
;   note N_OFF (255) : le canal se tait
;   duree 0          : fin de la partition, on reboucle au debut
; Chaque note attaque au volume "attaque" puis baisse d'un cran toutes les "vitesse" images
; jusqu'au volume "plancher" (enveloppe propre a chaque morceau, table MusicSongs ci-dessous).
;
; Le morceau se choisit depuis le script (musique <nom>) : engine.s (f_song) pose MusicRequest,
; l'IRQ demarre le morceau a l'image suivante. Ainsi le programme principal ne touche jamais
; lui-meme au AY, ce qui evite qu'une IRQ tombe au milieu d'une ecriture de registre.
;
; Exemple : ".byt N_C4, N_C2, 12" = do 4 a la melodie, do 2 a la basse, pendant 12 images
; (12/50 de seconde) ; ".byt N_xx, N_E2, 6" = la melodie tient sa note, la basse joue mi 2.
;

#define VIA_PORTA	$030F
#define VIA_PCR		$030C

; --- notes (gamme chromatique du mi 1 au do 6 ; S = diese, B ou F = bemol : N_AS4 = N_BB4 = N_BF4) ---
#define N_xx	0		; le canal continue sa note
#define N_OFF	255		; le canal se tait
#define N_E1	1		; 41.2 Hz
#define N_F1	2		; 43.7 Hz
#define N_FS1	3		; 46.2 Hz
#define N_GB1	3
#define N_GF1	3
#define N_G1	4		; 49.0 Hz
#define N_GS1	5		; 51.9 Hz
#define N_AB1	5
#define N_AF1	5
#define N_A1	6		; 55.0 Hz
#define N_AS1	7		; 58.3 Hz
#define N_BB1	7
#define N_BF1	7
#define N_B1	8		; 61.7 Hz
#define N_C2	9		; 65.4 Hz
#define N_CS2	10		; 69.3 Hz
#define N_DB2	10
#define N_DF2	10
#define N_D2	11		; 73.4 Hz
#define N_DS2	12		; 77.8 Hz
#define N_EB2	12
#define N_EF2	12
#define N_E2	13		; 82.4 Hz
#define N_F2	14		; 87.3 Hz
#define N_FS2	15		; 92.5 Hz
#define N_GB2	15
#define N_GF2	15
#define N_G2	16		; 98.0 Hz
#define N_GS2	17		; 103.8 Hz
#define N_AB2	17
#define N_AF2	17
#define N_A2	18		; 110.0 Hz
#define N_AS2	19		; 116.5 Hz
#define N_BB2	19
#define N_BF2	19
#define N_B2	20		; 123.5 Hz
#define N_C3	21		; 130.8 Hz
#define N_CS3	22		; 138.6 Hz
#define N_DB3	22
#define N_DF3	22
#define N_D3	23		; 146.8 Hz
#define N_DS3	24		; 155.6 Hz
#define N_EB3	24
#define N_EF3	24
#define N_E3	25		; 164.8 Hz
#define N_F3	26		; 174.6 Hz
#define N_FS3	27		; 185.0 Hz
#define N_GB3	27
#define N_GF3	27
#define N_G3	28		; 196.0 Hz
#define N_GS3	29		; 207.7 Hz
#define N_AB3	29
#define N_AF3	29
#define N_A3	30		; 220.0 Hz
#define N_AS3	31		; 233.1 Hz
#define N_BB3	31
#define N_BF3	31
#define N_B3	32		; 246.9 Hz
#define N_C4	33		; 261.6 Hz
#define N_CS4	34		; 277.2 Hz
#define N_DB4	34
#define N_DF4	34
#define N_D4	35		; 293.7 Hz
#define N_DS4	36		; 311.1 Hz
#define N_EB4	36
#define N_EF4	36
#define N_E4	37		; 329.6 Hz
#define N_F4	38		; 349.2 Hz
#define N_FS4	39		; 370.0 Hz
#define N_GB4	39
#define N_GF4	39
#define N_G4	40		; 392.0 Hz
#define N_GS4	41		; 415.3 Hz
#define N_AB4	41
#define N_AF4	41
#define N_A4	42		; 440.0 Hz
#define N_AS4	43		; 466.2 Hz
#define N_BB4	43
#define N_BF4	43
#define N_B4	44		; 493.9 Hz
#define N_C5	45		; 523.3 Hz
#define N_CS5	46		; 554.4 Hz
#define N_DB5	46
#define N_DF5	46
#define N_D5	47		; 587.3 Hz
#define N_DS5	48		; 622.3 Hz
#define N_EB5	48
#define N_EF5	48
#define N_E5	49		; 659.3 Hz
#define N_F5	50		; 698.5 Hz
#define N_FS5	51		; 740.0 Hz
#define N_GB5	51
#define N_GF5	51
#define N_G5	52		; 784.0 Hz
#define N_GS5	53		; 830.6 Hz
#define N_AB5	53
#define N_AF5	53
#define N_A5	54		; 880.0 Hz
#define N_AS5	55		; 932.3 Hz
#define N_BB5	55
#define N_BF5	55
#define N_B5	56		; 987.8 Hz
#define N_C6	57		; 1046.5 Hz

_MusicRequest	.byt 255		; morceau a demarrer (255 = aucun)
music_timer	.byt 0			; images restantes avant la ligne suivante de la partition
music_decay	.byt 0			; images restantes avant la prochaine baisse de volume
music_vol_a	.byt 0			; volume actuel du canal A (0-15)
music_vol_b	.byt 0			; volume actuel du canal B (0-15)
music_start	.byt 0,0		; debut du morceau (pour reboucler)
music_att_a	.byt 0			; enveloppe du morceau en cours
music_floor_a	.byt 0
music_att_b	.byt 0
music_floor_b	.byt 0
music_speed	.byt 0
music_len	.byt 0			; duree de la ligne en cours (images)
_MusicStop	.byt 0			; 1 : s'arreter a la fin de la prochaine note longue (musique fin)


;
; Les morceaux (MusicSongLo/Hi, MusicAttA, MusicFloorA, MusicAttB, MusicFloorB, MusicSpeed) sont
; dans datas\songs.s, genere par tools\gen_songs.py a partir des fichiers du dossier musiques\.
; Tous les morceaux du dossier y sont : d'abord ceux qu'appelle le script, dans l'ordre de leur premier
; appel (c'est leur numero), puis les autres, prets pour la suite ;
; le morceau 0 est celui de "musique on" au demarrage.
;


;
; Ecrit A dans le registre X de l'AY (A, X et Y preserves)
; Sur l'Oric, le AY n'est pas branche directement sur le bus : ses 8 lignes de donnees sont
; le port A du VIA, et ses 2 lignes de commande (BC1, BDIR) sont pilotees par CA2 / CB2 via le
; registre PCR. Ecrire un registre se fait donc en 2 temps :
;   1. numero du registre sur le port A, puis PCR = $FF ("latch adresse") et retour a $DD (repos)
;   2. valeur sur le port A, puis PCR = $FD ("ecriture") et retour a $DD
; Registres utilises : 0-1 periode A, 2-3 periode B, 4-5 periode C, 6 bruit, 7 mixer,
; 8 / 9 / 10 volumes A / B / C.
;
AyWrite
	stx VIA_PORTA
	pha
	lda #$FF			; latch adresse
	sta VIA_PCR
	lda #$DD			; inactif
	sta VIA_PCR
	pla
	sta VIA_PORTA
	pha
	lda #$FD			; ecriture donnee
	sta VIA_PCR
	lda #$DD
	sta VIA_PCR
	pla
	rts


MusicInit
	ldx #0				; morceau par defaut : le premier du dossier musiques
	jsr MusicStart
	lda #0
	ldx #8				; volumes A, B, C a zero
	jsr AyWrite
	inx
	jsr AyWrite
	inx
	jsr AyWrite
	ldx #7				; mixer : tons A et B, pas de bruit, port I/O en sortie
	lda #%01111100
	jsr AyWrite
	rts


; X = numero du morceau : on se place au debut, avec son enveloppe
MusicStart
	lda MusicSongLo,x
	sta music_start
	sta music_read+1
	lda MusicSongHi,x
	sta music_start+1
	sta music_read+2
	lda MusicAttA,x
	sta music_att_a
	lda MusicFloorA,x
	sta music_floor_a
	lda MusicAttB,x
	sta music_att_b
	lda MusicFloorB,x
	sta music_floor_b
	lda MusicSpeed,x
	sta music_speed
	lda #1
	sta music_timer
	sta music_decay
	lda #0
	sta music_len
	sta _MusicStop
	sta music_vol_a
	sta music_vol_b
	rts


;
; MusicPlay : appele par l'IRQ a chaque image (si _MusicOn)
;   1. si le script a demande un autre morceau, on le demarre
;   2. quand la duree de la ligne en cours est ecoulee, on lit la ligne suivante :
;      nouvelle periode + volume d'attaque pour chaque canal qui a une note
;   3. enveloppe : toutes les music_speed images, chaque volume baisse d'un cran
;   4. on envoie les deux volumes au AY
;
MusicPlay
	ldx _MusicRequest		; changement de morceau demande par le script
	cpx #255
	beq music_go
	jsr MusicStart
	lda #255
	sta _MusicRequest
music_go
	dec music_timer
	beq music_next_row
	jmp music_envelope		; (la ligne en cours continue)

music_next_row
	lda _MusicStop			; "musique fin" : on s'arrete apres une note longue (une ronde,
	beq music_row			; 64 images ou plus), la fin naturelle d'une phrase
	lda music_len
	cmp #64
	bcc music_row
	lda #0				; silence : l'IRQ n'appelle plus MusicPlay (SfxPlay coupe A et B)
	sta _MusicOn
	sta _MusicStop
	sta music_vol_a
	sta music_vol_b
	jmp music_volumes
music_row
	ldy #2
	jsr music_read			; duree
	bne music_row_ok
	lda music_start			; fin : on reboucle
	sta music_read+1
	lda music_start+1
	sta music_read+2
	jmp music_next_row
music_row_ok
	sta music_timer
	sta music_len

	ldy #0				; canal A (melodie)
	jsr music_read
	beq music_skip_a
	cmp #N_OFF
	bne music_note_a
	lda #0				; silence
	sta music_vol_a
	beq music_skip_a
music_note_a
	tay				; Y = numero de la note -> sa periode dans les tables
	lda NotePeriodLo,y
	ldx #0
	jsr AyWrite
	lda NotePeriodHi,y
	ldx #1
	jsr AyWrite
	lda music_att_a			; nouvelle note : on repart du volume d'attaque
	sta music_vol_a
music_skip_a

	ldy #1				; canal B (basse)
	jsr music_read
	beq music_skip_b
	cmp #N_OFF
	bne music_note_b
	lda #0
	sta music_vol_b
	beq music_skip_b
music_note_b
	tay
	lda NotePeriodLo,y
	ldx #2
	jsr AyWrite
	lda NotePeriodHi,y
	ldx #3
	jsr AyWrite
	lda music_att_b
	sta music_vol_b
music_skip_b

	clc				; ligne suivante
	lda music_read+1
	adc #3
	sta music_read+1
	bcc music_envelope
	inc music_read+2

music_envelope
	dec music_decay
	bne music_volumes
	lda music_speed
	sta music_decay
	lda music_vol_a			; une baisse, sans passer sous le plancher (un silence reste a 0)
	beq music_env_b
	cmp music_floor_a
	beq music_env_b
	bcc music_env_b
	dec music_vol_a
music_env_b
	lda music_vol_b
	beq music_volumes
	cmp music_floor_b
	beq music_volumes
	bcc music_volumes
	dec music_vol_b

music_volumes
	lda music_vol_a
	ldx #8
	jsr AyWrite
	lda music_vol_b
	ldx #9
	jsr AyWrite
	rts


; Lit l'octet Y de la ligne courante (adresse auto-modifiee), positionne Z
music_read
	lda $1234,y
	rts


;
; Periodes AY (horloge 1 MHz) : P = 62500 / frequence ; index 0 inutilise, puis N_E1 .. N_C6
;
NotePeriodLo
	.byt 0,<1517,<1432,<1351,<1276,<1204,<1136,<1073,<1012,<956,<902,<851,<804
	.byt <758,<716,<676,<638,<602,<568,<536,<506,<478,<451,<426,<402,<379
	.byt <358,<338,<319,<301,<284,<268,<253,<239,<225,<213,<201,<190,<179
	.byt <169,<159,<150,<142,<134,<127,<119,<113,<106,<100,<95,<89,<84
	.byt <80,<75,<71,<67,<63,<60
NotePeriodHi
	.byt 0,>1517,>1432,>1351,>1276,>1204,>1136,>1073,>1012,>956,>902,>851,>804
	.byt >758,>716,>676,>638,>602,>568,>536,>506,>478,>451,>426,>402,>379
	.byt >358,>338,>319,>301,>284,>268,>253,>239,>225,>213,>201,>190,>179
	.byt >169,>159,>150,>142,>134,>127,>119,>113,>106,>100,>95,>89,>84
	.byt >80,>75,>71,>67,>63,>60
