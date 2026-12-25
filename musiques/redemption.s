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
