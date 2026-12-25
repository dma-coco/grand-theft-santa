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
