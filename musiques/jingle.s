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
