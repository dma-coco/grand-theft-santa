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
