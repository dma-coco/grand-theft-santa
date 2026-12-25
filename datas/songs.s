; Fichier genere par tools/gen_songs.py a partir du dossier musiques\ - ne pas modifier
	.text
; morceaux : 0 jingle, 1 mrs_claus, 2 elf_invasion, 3 redemption, 4 mission_passed
MusicSongLo	.byt <Song_jingle,<Song_mrs_claus,<Song_elf_invasion,<Song_redemption,<Song_mission_passed
MusicSongHi	.byt >Song_jingle,>Song_mrs_claus,>Song_elf_invasion,>Song_redemption,>Song_mission_passed
MusicAttA	.byt 15,13,14,13,15
MusicFloorA	.byt 5,9,6,8,6
MusicAttB	.byt 12,12,13,11,12
MusicFloorB	.byt 4,8,7,7,6
MusicSpeed	.byt 3,5,2,6,3

Song_jingle			; musiques\jingle.s
; enveloppe 15 5 12 4 3		; clochette : attaque forte, decroit vite jusqu'a un plancher bas
;
; Jingle Bells (refrain) - domaine public - musique jingle dans demo.txt
; Ligne : note melodie (canal A), note basse (canal B), duree en frames (50 par seconde)
;

; Notes : N_xx (tenue), N_OFF (silence) et N_A1 .. N_C6 (dieses S, bemols B) : voir music.s

; Durees (noire = 20 frames, soit 150 bpm)
#define D_C  10		; croche
#define D_N  20		; noire
#define D_NP 30		; noire pointee
#define D_B  40		; blanche
#define D_R  80		; ronde

	; Jin-gle bells, jin-gle bells
	.byt N_E5,N_C3,D_N,  N_E5,N_xx,D_N,  N_E5,N_G2,D_B
	.byt N_E5,N_C3,D_N,  N_E5,N_xx,D_N,  N_E5,N_G2,D_B
	; jin-gle all the way
	.byt N_E5,N_C3,D_N,  N_G5,N_xx,D_N,  N_C5,N_G2,D_NP, N_D5,N_xx,D_C
	.byt N_E5,N_C3,D_R
	; oh what fun it is to ride
	.byt N_F5,N_F3,D_N,  N_F5,N_xx,D_N,  N_F5,N_C3,D_NP, N_F5,N_xx,D_C
	.byt N_F5,N_C3,D_N,  N_E5,N_xx,D_N,  N_E5,N_G2,D_N,  N_E5,N_xx,D_C, N_E5,N_xx,D_C
	; in a one horse o-pen sleigh, hey !
	.byt N_E5,N_D3,D_N,  N_D5,N_xx,D_N,  N_D5,N_A2,D_N,  N_E5,N_xx,D_N
	.byt N_D5,N_G2,D_B,  N_G5,N_D3,D_B

	; Jin-gle bells, jin-gle bells
	.byt N_E5,N_C3,D_N,  N_E5,N_xx,D_N,  N_E5,N_G2,D_B
	.byt N_E5,N_C3,D_N,  N_E5,N_xx,D_N,  N_E5,N_G2,D_B
	; jin-gle all the way
	.byt N_E5,N_C3,D_N,  N_G5,N_xx,D_N,  N_C5,N_G2,D_NP, N_D5,N_xx,D_C
	.byt N_E5,N_C3,D_R
	; oh what fun it is to ride
	.byt N_F5,N_F3,D_N,  N_F5,N_xx,D_N,  N_F5,N_C3,D_NP, N_F5,N_xx,D_C
	.byt N_F5,N_C3,D_N,  N_E5,N_xx,D_N,  N_E5,N_G2,D_N,  N_E5,N_xx,D_C, N_E5,N_xx,D_C
	; in a one horse o-pen sleigh
	.byt N_G5,N_G2,D_N,  N_G5,N_xx,D_N,  N_F5,N_B2,D_N,  N_D5,N_xx,D_N
	.byt N_C5,N_C3,D_R

	.byt 0,0,0		; fin -> reboucle


Song_mrs_claus			; musiques\mrs_claus.s
; enveloppe 13 9 12 8 5		; cabaret : decroit lentement et reste tenu
; ============================================================================
; PART 2 : MRS. CLAUS - "NORTH POLE STRIP-CLUB" (Jazz Noir / Cabaret Shuffle)
; musique mrs_claus dans demo.txt
; Format : .byt note_melodie, note_basse, duree (50 Hz = 1 sec)
; Temps = 36 frames (Shuffle : 24 + 12) | N_xx = 0 (tenue) | N_OFF = silence
; Notes definies dans music.s
; ============================================================================


; --- MESURE 1 : Dm (Walking bass sur Re mineur + theme chromatique) ---
    .byt N_A4,  N_D2,  24       ; Temps 1 (long) : La4 sur Re2
    .byt N_GS4, N_F2,  12       ; Temps 1 (court) : Sol#4 (approche chromatique)
    .byt N_A4,  N_A2,  24       ; Temps 2 (long) : La4 sur La2
    .byt N_OFF, N_B2,  12       ; Temps 2 (court) : respiration melodie, montee basse
    .byt N_C5,  N_C3,  24       ; Temps 3 (long) : Do5 sur Do3
    .byt N_B4,  N_A2,  12       ; Temps 3 (court) : Si4 (glissement)
    .byt N_A4,  N_F2,  36       ; Temps 4 : La4 tenu sur Fa2

; --- MESURE 2 : Gm7 (Transition vers Sol mineur) ---
    .byt N_G4,  N_G2,  24       ; Temps 1 (long) : Sol4 sur Sol2
    .byt N_FS4, N_AS2, 12       ; Temps 1 (court) : Fa#4 sur Sib2
    .byt N_G4,  N_D3,  24       ; Temps 2 (long) : Sol4 sur Re3
    .byt N_OFF, N_F3,  12       ; Temps 2 (court) : silence melodie
    .byt N_AS4, N_D3,  24       ; Temps 3 (long) : Sib4 sur Re3
    .byt N_A4,  N_AS2, 12       ; Temps 3 (court) : La4 sur Sib2
    .byt N_G4,  N_G2,  36       ; Temps 4 : Sol4 tenu sur Sol2

; --- MESURE 3 : Dm (Retour sur Re mineur, reponse blues) ---
    .byt N_F4,  N_D2,  24       ; Temps 1 (long) : Fa4 sur Re2
    .byt N_E4,  N_F2,  12       ; Temps 1 (court) : Mi4 sur Fa2
    .byt N_D4,  N_A2,  24       ; Temps 2 (long) : Re4 sur La2
    .byt N_OFF, N_C3,  12       ; Temps 2 (court) : silence melodie
    .byt N_F4,  N_D3,  24       ; Temps 3 (long) : Fa4 sur Re3
    .byt N_GS4, N_C3,  12       ; Temps 3 (court) : Sol#4 (note blues)
    .byt N_A4,  N_A2,  36       ; Temps 4 : La4 tenu sur La2

; --- MESURE 4 : A7 (Tension dominante facon cabaret) ---
    .byt N_E4,  N_A1,  24       ; Temps 1 (long) : Mi4 sur La1
    .byt N_G4,  N_CS2, 12       ; Temps 1 (court) : Sol4 sur Do#2
    .byt N_AS4, N_E2,  24       ; Temps 2 (long) : Sib4 (b9 jazz) sur Mi2
    .byt N_A4,  N_G2,  12       ; Temps 2 (court) : La4 sur Sol2
    .byt N_G4,  N_E2,  24       ; Temps 3 (long) : Sol4 sur Mi2
    .byt N_E4,  N_CS2, 12       ; Temps 3 (court) : Mi4 sur Do#2
    .byt N_CS4, N_A1,  36       ; Temps 4 : Do#4 tenu sur La1

; --- MESURE 5 : Dm (Reprise du theme un cran plus haut) ---
    .byt N_D5,  N_D2,  24       ; Temps 1 (long) : Re5 sur Re2
    .byt N_CS5, N_F2,  12       ; Temps 1 (court) : Do#5 sur Fa2
    .byt N_D5,  N_A2,  24       ; Temps 2 (long) : Re5 sur La2
    .byt N_OFF, N_B2,  12       ; Temps 2 (court) : respiration
    .byt N_C5,  N_C3,  24       ; Temps 3 (long) : Do5 sur Do3
    .byt N_A4,  N_A2,  12       ; Temps 3 (court) : La4 sur La2
    .byt N_F4,  N_F2,  36       ; Temps 4 : Fa4 tenu sur Fa2

; --- MESURE 6 : Bb7 -> A7 (Descente chromatique typique Film Noir) ---
    .byt N_G4,  N_AS1, 24       ; Temps 1 (long) : Sol4 sur Sib1
    .byt N_GS4, N_D2,  12       ; Temps 1 (court) : Sol#4 sur Re2
    .byt N_A4,  N_F2,  24       ; Temps 2 (long) : La4 sur Fa2
    .byt N_OFF, N_E2,  12       ; Temps 2 (court) : silence melodie
    .byt N_G4,  N_A1,  24       ; Temps 3 (long) : Sol4 sur La1
    .byt N_E4,  N_CS2, 12       ; Temps 3 (court) : Mi4 sur Do#2
    .byt N_CS4, N_E2,  36       ; Temps 4 : Do#4 tenu sur Mi2

; --- MESURE 7 : Dm -> Gm6 (Resolution douce) ---
    .byt N_D4,  N_D2,  24       ; Temps 1 (long) : Re4 sur Re2
    .byt N_F4,  N_A2,  12       ; Temps 1 (court) : Fa4 sur La2
    .byt N_A4,  N_D3,  24       ; Temps 2 (long) : La4 sur Re3
    .byt N_xx,  N_B2,  12       ; Temps 2 (court) : La4 continue (tenue), basse descend
    .byt N_G4,  N_G2,  24       ; Temps 3 (long) : Sol4 sur Sol2
    .byt N_E4,  N_AS2, 12       ; Temps 3 (court) : Mi4 sur Sib2
    .byt N_F4,  N_A2,  36       ; Temps 4 : Fa4 tenu sur La2

; --- MESURE 8 : Dm -> A7 (Turnaround / Relance de la boucle) ---
    .byt N_D4,  N_D2,  36       ; Temps 1 : Re4 tenu sur Re2
    .byt N_OFF, N_F2,  36       ; Temps 2 : silence melodie, basse monte sur Fa2
    .byt N_A4,  N_G2,  24       ; Temps 3 (long) : clin d'oeil final La4 sur Sol2
    .byt N_GS4, N_GS2, 12       ; Temps 3 (court) : Sol#4 sur Sol#2
    .byt N_A4,  N_A2,  36       ; Temps 4 : La4 sur La2 (pret a boucler sur Mesure 1)

; --- FIN & BOUCLE ---
    .byt 0, 0, 0


Song_elf_invasion			; musiques\elf_invasion.s
; enveloppe 14 6 13 7 2		; martial : attaque seche, chute rapide (staccato)
; ============================================================================
; PART 3 : INVASION DES LUTINS - "ELF COMMANDO ASSAULT" (Action / Martial)
; musique elf_invasion dans demo.txt
; Format : .byt note_melodie, note_basse, duree (50 Hz = 1 sec)
; Tempo rapide : 1 temps = 20 frames | Croche = 10 frames | Double = 5 frames
; N_xx = 0 (tenue) | N_OFF = silence ($FF)
; Chaque mesure fait 80 frames (1,6 s), la boucle 640 frames (12,8 s).
; ============================================================================

; --- MESURE 1 : Em (Ligne de basse galloping commando + appel militaire) ---
    .byt N_E4,  N_E2,  10       ; Croche 1 : Mi4 sur Mi2
    .byt N_OFF, N_E2,  5        ; Double : staccato melodie, galop basse
    .byt N_E4,  N_E3,  5        ; Double : Mi4 + octave basse Mi3
    .byt N_G4,  N_E2,  10       ; Croche 2 : Sol4 sur Mi2
    .byt N_B4,  N_E2,  10       ; Croche 3 : Si4 sur Mi2
    .byt N_E5,  N_D3,  10       ; Croche 4 : Mi5 sur Re3
    .byt N_D5,  N_B2,  10       ; Croche 5 : Re5 sur Si2
    .byt N_B4,  N_G2,  10       ; Croche 6 : Si4 sur Sol2
    .byt N_G4,  N_E2,  10       ; Croche 7 : Sol4 sur Mi2

; --- MESURE 2 : Em -> C (Detournement agressif de "Jingle Bells" en mineur !) ---
    .byt N_G4,  N_C2,  10       ; "Jin-" (Sol4 sur Do2)
    .byt N_G4,  N_C3,  10       ; "-gle"
    .byt N_G4,  N_C2,  15       ; "bells!" (tenu 1.5 croche)
    .byt N_OFF, N_G2,  5        ; coupure seche
    .byt N_G4,  N_C2,  10       ; "Jin-"
    .byt N_G4,  N_C3,  10       ; "-gle"
    .byt N_G4,  N_B2,  15       ; "bells!"
    .byt N_OFF, N_G2,  5        ; coupure seche

; --- MESURE 3 : Am -> B7 (Suite "Jingle all the way" version SWAT) ---
    .byt N_G4,  N_A1,  10       ; "Jin-" (Sol4 sur La1)
    .byt N_B4,  N_A2,  10       ; "-gle" (tierce majeure tendue Si4)
    .byt N_E4,  N_C2,  15       ; "all" (Mi4 sur Do2)
    .byt N_FS4, N_E2,  5        ; "the" (Fa#4)
    .byt N_G4,  N_B1,  20       ; "WAY!" (Sol4 sur Si1 - tenue 1 temps)
    .byt N_A4,  N_DS2, 10       ; Montee tension : La4 sur Re#2
    .byt N_B4,  N_FS2, 10       ; Si4 sur Fa#2

; --- MESURE 4 : Em -> B7 (Rafale rythmique & relance) ---
    .byt N_C5,  N_E2,  10       ; Do5 sur Mi2
    .byt N_B4,  N_E3,  10       ; Si4 sur Mi3
    .byt N_A4,  N_D2,  10       ; La4 sur Re2
    .byt N_G4,  N_D3,  10       ; Sol4 sur Re3
    .byt N_FS4, N_B1,  10       ; Fa#4 sur Si1
    .byt N_DS4, N_FS2, 10       ; Re#4 sur Fa#2
    .byt N_B3,  N_B1,  10       ; Si3 sur Si1
    .byt N_OFF, N_DS2, 10       ; Silence melodie, basse prepare le retour

; --- MESURE 5 : Em (Assaut des lutins en jetpack - arpeges rapides) ---
    .byt N_E5,  N_E2,  10       ; Mi5 sur Mi2
    .byt N_B4,  N_E2,  5        ; Si4 (galop)
    .byt N_G4,  N_E3,  5        ; Sol4
    .byt N_E5,  N_E2,  10       ; Mi5
    .byt N_D5,  N_D2,  10       ; Re5 sur Re2
    .byt N_C5,  N_C2,  10       ; Do5 sur Do2
    .byt N_B4,  N_C3,  10       ; Si4 sur Do3
    .byt N_A4,  N_A1,  10       ; La4 sur La1
    .byt N_G4,  N_A2,  10       ; Sol4 sur La2

; --- MESURE 6 : C -> D (Citation heroique de "We Wish You a Merry Christmas") ---
    .byt N_D4,  N_C2,  10       ; "We" (Re4 sur Do2)
    .byt N_G4,  N_G2,  10       ; "wish" (Sol4)
    .byt N_G4,  N_C2,  5        ; "you"
    .byt N_A4,  N_E2,  5        ; "a"
    .byt N_G4,  N_G2,  5        ; "mer-"
    .byt N_FS4, N_C3,  5        ; "-ry"
    .byt N_E4,  N_D2,  10       ; "Christ-" (Mi4 sur Re2)
    .byt N_E4,  N_A2,  10       ; "-mas"
    .byt N_E4,  N_D3,  10       ; "!"
    .byt N_OFF, N_FS2, 10       ; Respiration

; --- MESURE 7 : B7 -> Em (Descente chromatique d'alarme) ---
; (la partition recue s'arretait ici : mesures 7 et 8 completees par Claude, a remplacer au besoin)
    .byt N_A4,  N_B1,  10       ; La4 sur Si1
    .byt N_GS4, N_B2,  10       ; Sol#4
    .byt N_G4,  N_DS2, 10       ; Sol4 sur Re#2
    .byt N_FS4, N_FS2, 10       ; Fa#4 sur Fa#2
    .byt N_F4,  N_A2,  10       ; Fa4 sur La2
    .byt N_E4,  N_B1,  10       ; Mi4 sur Si1
    .byt N_DS4, N_DS2, 10       ; Re#4 (sensible)
    .byt N_OFF, N_FS2, 10       ; Silence, la basse tient la tension

; --- MESURE 8 : Em (Retour de l'appel militaire, relance de la boucle) ---
    .byt N_E4,  N_E2,  10       ; Mi4 sur Mi2
    .byt N_OFF, N_E2,  5        ; galop
    .byt N_E4,  N_E3,  5        ; Mi4 + Mi3
    .byt N_B3,  N_E2,  10       ; Si3
    .byt N_E4,  N_E3,  10       ; Mi4
    .byt N_G4,  N_E2,  10       ; Sol4
    .byt N_B4,  N_E3,  10       ; Si4
    .byt N_E5,  N_E2,  10       ; Mi5 : sommet
    .byt N_OFF, N_B1,  10       ; coupure, Si1 relance la mesure 1

    .byt 0,0,0                  ; fin : on reboucle


Song_redemption			; musiques\redemption.s
; enveloppe 13 8 11 7 6		; dramatique : attaque douce, notes tenues longtemps
; ============================================================================
; PART 4 : L'AFFRONTEMENT & LA REDEMPTION - "BUSTED & FORGIVEN"
; musique redemption dans demo.txt
; Format : .byt note_melodie, note_basse, duree (50 Hz = 1 sec)
; Tempo : 1 temps = 30 frames | Croche = 15 frames | N_xx = 0 | N_OFF = $FF
; Chaque mesure fait 120 frames (2,4 s), la boucle 960 frames (19,2 s).
; ============================================================================

; --- MESURE 1 : Cm (Tension dramatique - Don Claus est cerne) ---
    .byt N_G4,  N_C2,  15       ; Croche 1 : Sol4 sur pedale Do2
    .byt N_GS4, N_C2,  15       ; Croche 2 : Lab4 (seconde mineure menacante)
    .byt N_G4,  N_C3,  15       ; Croche 3 : Sol4 sur octave Do3
    .byt N_FS4, N_C2,  15       ; Croche 4 : Fa#4 (triton diabolique)
    .byt N_G4,  N_G2,  30       ; Temps 3 : Sol4 tenu sur Sol2
    .byt N_OFF, N_DS2, 15       ; Temps 4a : silence melodie, basse Mib2
    .byt N_D4,  N_D2,  15       ; Temps 4b : Re4 sur Re2

; --- MESURE 2 : Fm -> G7 (L'etau se resserre - clin d'oeil dramatique) ---
    .byt N_F4,  N_F1,  15       ; Croche 1 : Fa4 sur Fa1
    .byt N_GS4, N_C2,  15       ; Croche 2 : Lab4 sur Do2
    .byt N_C5,  N_F2,  15       ; Croche 3 : Do5 sur Fa2
    .byt N_B4,  N_D2,  15       ; Croche 4 : Si4 sur Re2
    .byt N_G4,  N_G1,  30       ; Temps 3 : Sol4 tenu sur Sol1
    .byt N_D4,  N_G2,  15       ; Temps 4a : Re4 sur Sol2
    .byt N_B3,  N_F2,  15       ; Temps 4b : Si3 sur Fa2

; --- MESURE 3 : Cm -> Ab7 (Le face-a-face - citation sombre de Douce Nuit) ---
    .byt N_G4,  N_C2,  22       ; "Dou-" (Sol4 pointe sur Do2)
    .byt N_A4,  N_G2,  8        ; "-ce" (La4)
    .byt N_G4,  N_C3,  15       ; "nuit" (Sol4)
    .byt N_DS4, N_AS2, 15       ; (Mib4 sur Sib2)
    .byt N_G4,  N_GS1, 22       ; "Sain-" (Sol4 sur Lab1)
    .byt N_A4,  N_DS2, 8        ; "-te" (La4)
    .byt N_G4,  N_GS2, 15       ; "nuit..." (Sol4)
    .byt N_DS4, N_G2,  15       ; (Mib4 sur Sol2)

; --- MESURE 4 : G7sus4 -> G7 (Le point de rupture - Don Claus baisse les armes) ---
    .byt N_D5,  N_G1,  30       ; Temps 1 : Re5 tenu sur Sol1
    .byt N_C5,  N_D2,  15       ; Temps 2a : Do5 (quarte suspendue)
    .byt N_B4,  N_G2,  15       ; Temps 2b : Si4 (resolution)
    .byt N_G4,  N_F2,  30       ; Temps 3 : Sol4 sur Fa2
    .byt N_OFF, N_D2,  15       ; Temps 4a : silence (les billets brulent)
    .byt N_D4,  N_B1,  15       ; Temps 4b : Re4 doux sur Si1

; --- MESURE 5 : Eb (LA REDEMPTION - Ouverture lumineuse en Mib majeur) ---
    .byt N_BF4, N_DS2, 30       ; Temps 1 : Sib4 chaleureux sur Mib2
    .byt N_G4,  N_BF2, 15       ; Temps 2a : Sol4 sur Sib2
    .byt N_BF4, N_DS3, 15       ; Temps 2b : Sib4 sur Mib3
    .byt N_C5,  N_C2,  30       ; Temps 3 : Do5 sur Do2
    .byt N_G4,  N_G2,  30       ; Temps 4 : Sol4 tenu sur Sol2

; --- MESURE 6 : Ab -> Bb (La liste des enfants sages - emotion) ---
    .byt N_AF4, N_AF1, 30       ; Temps 1 : Lab4 sur Lab1
    .byt N_G4,  N_DS2, 15       ; Temps 2a : Sol4 sur Mib2
    .byt N_F4,  N_AF2, 15       ; Temps 2b : Fa4 sur Lab2
    .byt N_G4,  N_BF1, 30       ; Temps 3 : Sol4 sur Sib1
    .byt N_BF4, N_F2,  30       ; Temps 4 : Sib4 tenu sur Fa2

; --- MESURE 7 : Cm -> Fm7 (Retour de l'esprit de Noel) ---
    .byt N_DS5, N_C2,  30       ; Temps 1 : Mib5 sur Do2
    .byt N_D5,  N_G2,  15       ; Temps 2a : Re5 sur Sol2
    .byt N_C5,  N_C3,  15       ; Temps 2b : Do5 sur Do3
    .byt N_BF4, N_F1,  30       ; Temps 3 : Sib4 sur Fa1
    .byt N_AF4, N_C2,  15       ; Temps 4a : Lab4 sur Do2
    .byt N_G4,  N_AF2, 15       ; Temps 4b : Sol4 sur Lab2

; --- MESURE 8 : Bb7 -> Eb (Pardon des lutins & relance douce) ---
    .byt N_F4,  N_BF1, 30       ; Temps 1 : Fa4 sur Sib1
    .byt N_G4,  N_F2,  15       ; Temps 2a : Sol4 sur Fa2
    .byt N_F4,  N_D2,  15       ; Temps 2b : Fa4 sur Re2
    .byt N_DS4, N_DS2, 45       ; Temps 3-4a : Mib4 resolu sur Mib2
    .byt N_OFF, N_BF1, 15       ; Temps 4b : respiration avant boucle

; --- FIN & BOUCLE ---
    .byt 0, 0, 0


Song_mission_passed			; musiques\mission_passed.s
; enveloppe 15 6 12 6 3		; fanfare : attaque franche, chute moyenne
; ============================================================================
; PART 5 : OUTRO & CREDITS - "MISSION PASSED! RESPECT +"
; musique mission_passed dans demo.txt
; Format : .byt note_melodie, note_basse, duree (50 Hz = 1 sec)
; Tempo : 1 temps = 24 frames | Croche = 12 frames | Double = 6 frames
; N_xx = 0 (tenue) | N_OFF = silence ($FF)
; Chaque mesure fait 96 frames (1,92 s), la boucle 768 frames (15,4 s).
; ============================================================================

; --- MESURE 1 : INTRO JINGLE "MISSION PASSED!" (Fanfare GTA) ---
    .byt N_G4,  N_G1,  12       ; Croche 1 : Sol4 sur Sol1
    .byt N_B4,  N_D2,  12       ; Croche 2 : Si4 sur Re2
    .byt N_D5,  N_G2,  12       ; Croche 3 : Re5 sur Sol2
    .byt N_G5,  N_B2,  36       ; Temps 2-3 : Sol5 triomphant !
    .byt N_FS5, N_A2,  12       ; Croche 7 : Fa#5
    .byt N_G5,  N_G2,  12       ; Croche 8 : Sol5

; --- MESURE 2 : SUITE JINGLE "RESPECT +" (Accord suspendu funk) ---
    .byt N_A5,  N_C2,  24       ; Temps 1 : La5 sur Do2
    .byt N_G5,  N_E2,  12       ; Temps 2a : Sol5 sur Mi2
    .byt N_E5,  N_G2,  12       ; Temps 2b : Mi5 sur Sol2
    .byt N_D5,  N_D2,  36       ; Temps 3-4a : Re5 tenu sur Re2
    .byt N_OFF, N_D3,  12       ; Temps 4b : coup de basse funk octave

; --- MESURE 3 : G (Envol du traineau - Theme joyeux & groove) ---
    .byt N_B4,  N_G2,  12       ; "Jin-" (Si4 sur Sol2)
    .byt N_B4,  N_G2,  12       ; "-gle"
    .byt N_B4,  N_D3,  24       ; "bells!" (Si4 sur Re3)
    .byt N_B4,  N_G2,  12       ; "Jin-"
    .byt N_B4,  N_B2,  12       ; "-gle"
    .byt N_B4,  N_D3,  24       ; "bells!"

; --- MESURE 4 : G -> C (Suite du theme de Noel lumineux) ---
    .byt N_B4,  N_G2,  12       ; "Jin-" (Si4 sur Sol2)
    .byt N_D5,  N_B2,  12       ; "-gle" (Re5 sur Si2)
    .byt N_G4,  N_C2,  18       ; "all" (Sol4 sur Do2)
    .byt N_A4,  N_E2,  6        ; "the" (La4)
    .byt N_B4,  N_G2,  36       ; "WAY!" (Si4 tenu sur Sol2)
    .byt N_OFF, N_E2,  12       ; Respiration

; --- MESURE 5 : C -> G (Joie & cadeaux - basse bondissante) ---
    .byt N_C5,  N_C2,  12       ; Do5 sur Do2
    .byt N_C5,  N_G2,  12       ; Do5 sur Sol2
    .byt N_C5,  N_C3,  18       ; Do5 sur Do3
    .byt N_C5,  N_G2,  6        ; Do5 sur Sol2
    .byt N_C5,  N_G1,  12       ; Do5 sur Sol1
    .byt N_B4,  N_D2,  12       ; Si4 sur Re2
    .byt N_B4,  N_G2,  12       ; Si4 sur Sol2
    .byt N_B4,  N_B2,  12       ; Si4 sur Si2

; --- MESURE 6 : A7 -> D7 (Clin d'oeil "Oh what fun it is to ride") ---
    .byt N_B4,  N_A1,  12       ; Si4 sur La1
    .byt N_A4,  N_E2,  12       ; La4 sur Mi2
    .byt N_A4,  N_A2,  12       ; La4 sur La2
    .byt N_B4,  N_CS3, 12       ; Si4 sur Do#3
    .byt N_A4,  N_D2,  24       ; La4 sur Re2
    .byt N_D5,  N_A2,  24       ; Re5 sur La2

; --- MESURE 7 : G -> C (Citation "We Wish You a Merry Christmas" en majeur) ---
    .byt N_D4,  N_G1,  12       ; "We" (Re4 sur Sol1)
    .byt N_G4,  N_B1,  12       ; "wish" (Sol4 sur Si1)
    .byt N_G4,  N_D2,  6        ; "you"
    .byt N_A4,  N_G2,  6        ; "a"
    .byt N_G4,  N_B2,  6        ; "mer-"
    .byt N_FS4, N_D3,  6        ; "-ry"
    .byt N_E4,  N_C2,  12       ; "Christ-" (Mi4 sur Do2)
    .byt N_E4,  N_G2,  12       ; "-mas"
    .byt N_E4,  N_C3,  12       ; "!"
    .byt N_OFF, N_G2,  12       ; Respiration

; --- MESURE 8 : D7 -> G (Cadence finale heroique + relance) ---
    .byt N_A4,  N_D2,  12       ; La4 sur Re2
    .byt N_B4,  N_FS2, 12       ; Si4 sur Fa#2
    .byt N_C5,  N_A2,  12       ; Do5 sur La2
    .byt N_A4,  N_C3,  12       ; La4 sur Do3
    .byt N_G4,  N_G2,  36       ; Sol4 resolu sur Sol2
    .byt N_OFF, N_D2,  12       ; Relance basse sur Re2

; --- FIN & BOUCLE ---
    .byt 0, 0, 0

