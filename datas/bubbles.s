; Fichier genere par tools/gen_bubbles.py (cadre en 9 caracteres, fonte de la ROM en gras)
; Ne pas modifier a la main.
	.text
#define BUBBLE_COUNT 13

; cadre : vide, coins et cotes, pointe vers la gauche, pointe vers la droite (8 octets chacun)
BubbleTiles
	.byt $40,$40,$40,$40,$40,$40,$40,$40	; vide
	.byt $4F,$50,$60,$60,$60,$60,$60,$60	; coin_hg
	.byt $7F,$40,$40,$40,$40,$40,$40,$40	; haut
	.byt $7C,$42,$41,$41,$41,$41,$41,$41	; coin_hd
	.byt $60,$60,$60,$60,$60,$60,$60,$60	; gauche
	.byt $41,$41,$41,$41,$41,$41,$41,$41	; droite
	.byt $60,$60,$60,$60,$60,$60,$50,$4F	; coin_bg
	.byt $40,$40,$40,$40,$40,$40,$40,$7F	; bas
	.byt $41,$41,$41,$41,$41,$41,$42,$7C	; coin_bd
	.byt $62,$64,$64,$68,$68,$70,$60,$40	; pointe
	.byt $51,$49,$49,$45,$45,$43,$41,$40	; pointe en miroir


BubbleDataLo
	.byt <BubbleData_0,<BubbleData_1,<BubbleData_2,<BubbleData_3,<BubbleData_4,<BubbleData_5,<BubbleData_6,<BubbleData_7,<BubbleData_8,<BubbleData_9,<BubbleData_10,<BubbleData_11,<BubbleData_12
BubbleDataHi
	.byt >BubbleData_0,>BubbleData_1,>BubbleData_2,>BubbleData_3,>BubbleData_4,>BubbleData_5,>BubbleData_6,>BubbleData_7,>BubbleData_8,>BubbleData_9,>BubbleData_10,>BubbleData_11,>BubbleData_12

BubbleData_0		; FINI NOEL ! / MOI, DON CLAUS, / J AI PRIS LE / POUVOIR. FINI / LES JOUETS EN / BOIS
	.byt 22,101,16,6,22,0,0	; colonne, ligne, largeur, hauteur, pointe, a droite, 1re ligne
	.byt 2,70,73,78,73,32,78,79,69,76,32,33,$FF
	.byt 0,77,79,73,44,32,68,79,78,32,67,76,65,85,83,44,$FF
	.byt 2,74,39,65,73,32,80,82,73,83,32,76,69,$FF
	.byt 1,80,79,85,86,79,73,82,46,32,70,73,78,73,$FF
	.byt 1,76,69,83,32,74,79,85,69,84,83,32,69,78,$FF
	.byt 6,66,79,73,83,$FF
	.byt $FE

BubbleData_1		; JE CONTROLE LE / TRAFIC DE SUCRE / GLACE (SUCRE / D ORGE COUPE A / LA NEIGE) ET DE / CONSOLES RETRO / DE CONTREBANDE.
	.byt 22,101,16,7,22,0,0	; colonne, ligne, largeur, hauteur, pointe, a droite, 1re ligne
	.byt 1,74,69,32,67,79,78,84,82,79,76,69,32,76,69,$FF
	.byt 0,84,82,65,70,73,67,32,68,69,32,83,85,67,82,69,$FF
	.byt 2,71,76,65,67,69,32,40,83,85,67,82,69,$FF
	.byt 1,68,39,79,82,71,69,32,67,79,85,80,69,32,65,$FF
	.byt 0,76,65,32,78,69,73,71,69,41,32,69,84,32,68,69,$FF
	.byt 1,67,79,78,83,79,76,69,83,32,82,69,84,82,79,$FF
	.byt 0,68,69,32,67,79,78,84,82,69,66,65,78,68,69,46,$FF
	.byt $FE

BubbleData_2		; QUE SE PASSE T IL ICI ?
	.byt 0,101,23,1,24,1,0	; colonne, ligne, largeur, hauteur, pointe, a droite, 1re ligne
	.byt 0,81,85,69,32,83,69,32,80,65,83,83,69,32,84,32,73,76,32,73,67,73,32,63,$FF
	.byt $FE

BubbleData_3		; QUE FAIS TU LA ? / RETOURNE A  / TES FOURNEAUX
	.byt 1,101,17,3,5,0,0	; colonne, ligne, largeur, hauteur, pointe, a droite, 1re ligne
	.byt 0,81,85,69,32,70,65,73,83,32,84,85,32,76,65,32,63,$FF
	.byt 3,82,69,84,79,85,82,78,69,32,65,32,$FF
	.byt 2,84,69,83,32,70,79,85,82,78,69,65,85,88,$FF
	.byt $FE

BubbleData_4		; TU VAS RETOURNER AU POLE !
	.byt 0,101,26,1,24,1,0	; colonne, ligne, largeur, hauteur, pointe, a droite, 1re ligne
	.byt 0,84,85,32,86,65,83,32,82,69,84,79,85,82,78,69,82,32,65,85,32,80,79,76,69,32,33,$FF
	.byt $FE

BubbleData_5		; HOU HOU, JE / SUIS DE RETOUR
	.byt 0,70,14,2,4,0,0	; colonne, ligne, largeur, hauteur, pointe, a droite, 1re ligne
	.byt 1,72,79,85,32,72,79,85,44,32,74,69,$FF
	.byt 0,83,85,73,83,32,68,69,32,82,69,84,79,85,82,$FF
	.byt $FE

BubbleData_6		; QUE VEUX-TU ?
	.byt 25,104,13,1,36,0,0	; colonne, ligne, largeur, hauteur, pointe, a droite, 1re ligne
	.byt 0,81,85,69,32,86,69,85,88,45,84,85,32,63,$FF
	.byt $FE

BubbleData_7		; SALUT LES AMIS
	.byt 0,78,14,1,4,0,0	; colonne, ligne, largeur, hauteur, pointe, a droite, 1re ligne
	.byt 0,83,65,76,85,84,32,76,69,83,32,65,77,73,83,$FF
	.byt $FE

BubbleData_8		; DE RETOUR POUR / LA DISTRIBUTION
	.byt 0,70,15,2,4,0,0	; colonne, ligne, largeur, hauteur, pointe, a droite, 1re ligne
	.byt 0,68,69,32,82,69,84,79,85,82,32,80,79,85,82,$FF
	.byt 0,76,65,32,68,73,83,84,82,73,66,85,84,73,79,78,$FF
	.byt $FE

BubbleData_9		; EXCELLENT
	.byt 12,46,11,1,17,0,0	; colonne, ligne, largeur, hauteur, pointe, a droite, 1re ligne
	.byt 1,69,88,67,69,76,76,69,78,84,$FF
	.byt $FE

BubbleData_10		; NOUS AVONS / PREPARE LE / TRAINEAU
	.byt 12,22,14,4,17,0,0	; colonne, ligne, largeur, hauteur, pointe, a droite, 1re ligne
	.byt 2,78,79,85,83,32,65,86,79,78,83,$FF
	.byt 2,80,82,69,80,65,82,69,32,76,69,$FF
	.byt 3,84,82,65,73,78,69,65,85,$FF
	.byt $FE

BubbleData_11		; C EST PARTI / POUR LA / TOURNEE DES / CHEMINEES
	.byt 24,80,13,4,30,0,0	; colonne, ligne, largeur, hauteur, pointe, a droite, 1re ligne
	.byt 1,67,39,69,83,84,32,80,65,82,84,73,$FF
	.byt 3,80,79,85,82,32,76,65,$FF
	.byt 1,84,79,85,82,78,69,69,32,68,69,83,$FF
	.byt 2,67,72,69,77,73,78,69,69,83,$FF
	.byt $FE

BubbleData_12		; JOYEUX NOEL, / MISS SANTA
	.byt 13,100,16,2,13,0,0	; colonne, ligne, largeur, hauteur, pointe, a droite, 1re ligne
	.byt 2,74,79,89,69,85,88,32,78,79,69,76,44,$FF
	.byt 3,77,73,83,83,32,83,65,78,84,65,$FF
	.byt $FE
