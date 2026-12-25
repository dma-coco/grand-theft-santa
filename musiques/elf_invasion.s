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
