	.text
;
; Interruption 50 Hz (Oric Atmos)
; Le timer 1 du VIA 6522 declenche l'IRQ toutes les 20000 cycles (1 MHz / 20000 = 50 Hz).
; On remplace entierement le gestionnaire de la ROM (clavier et curseur ne sont plus geres).
;
; Deroulement d'une interruption (IrqHandler) :
;   1. sauvegarde A, X, Y (le programme principal a ete interrompu n'importe ou)
;   2. acquitte le timer (sinon l'IRQ se redeclencherait aussitot)
;   3. _FrameCounter + 1 : c'est ce que guette VSync dans la boucle de main.s
;   4. un pas de musique (canaux A et B du AY) puis des bruitages (canal C)
;   5. restaure les registres et revient la ou le programme en etait (rti)
;

#define VIA_ORB		$0300		; port B : lignes du clavier (r_fin)
#define VIA_T1CL	$0304
#define VIA_T1LL	$0306
#define VIA_T1LH	$0307
#define VIA_ACR		$030B
#define VIA_IER		$030E
#define IRQ_VECTOR	$0245		; Atmos : l'IRQ saute en $0244 (JMP xxxx)

; Compteur incremente a chaque frame (lisible depuis le C)
_FrameCounter	.byt 0


; (IrqInstall, qui met l'interruption en place, est dans demarrage.s)

;
; HiresMode : passe l'ecran en mode HIRES, sans la ROM.
; L'attribut 30 (HIRES, 50 Hz) est pose en $BF40 : en mode TEXTE c'est la ligne 24 de l'ecran
; ($BB80 + 24*40), que le circuit video lit et qui le fait passer en HIRES ; en HIRES, $BF40-$BF67
; n'est ni dans l'image ($A000-$BF3F) ni dans les 3 lignes de texte ($BF68) : l'octet n'abime rien.
; Le mode reste HIRES tant qu'aucun attribut de mode TEXTE n'est rencontre.
; Contrairement au hires() de la ROM, l'ecran n'est pas efface : engine.s (ScreenEnd) appelle
; HiresMode une fois la premiere image affichee, la demo reste sur l'ecran de chargement avant.
;
_HiresMode
	lda #30
	sta $BF40
	rts


;
; void VSync(void) : attend la prochaine frame
;
_VSync
	lda _FrameCounter		; valeur actuelle du compteur...
vsync_wait
	cmp _FrameCounter		; ...on boucle tant que l'IRQ ne l'a pas change
	beq vsync_wait
	rts


; Gestionnaire d'interruption : appele par la ROM via le vecteur $0245, 50 fois par seconde
IrqHandler
	pha				; sauvegarde des registres du programme interrompu
	txa
	pha
	tya
	pha

	bit VIA_T1CL			; acquitte l'interruption du timer 1
	inc _FrameCounter
	lda _MusicOn			; musique (canaux A et B), sauf si elle est coupee
	beq irq_no_music
	jsr MusicPlay
irq_no_music
	jsr SfxPlay			; bruitages (canal C)

	pla				; restauration dans l'ordre inverse : Y, X, A
	tay
	pla
	tax
	pla
	rti


; r_fin : commande "fin" (RunTable, engine.s), appelee a chaque image une fois la demo finie.
; La touche ESC rend la main au BASIC (ResetCode, demarrage.s : copiee en RESET_BUF au demarrage).
; Clavier : le port A du AY (registre 14) choisit la colonne (bit a 0), les bits 0-2 du port B
; du VIA la ligne ; le bit 3 passe a 1 si la touche est enfoncee. ESC = colonne 5, ligne 1.
; Sans IRQ : elle ecrit aussi dans le AY (musique, bruitages).
r_fin
	sei
	jsr EscKey
	beq fin_rts
	jmp RESET_BUF
fin_rts
	cli
	rts

; Lit la touche ESC : Z = 0 si elle est enfoncee (IRQ coupee)
EscKey
	ldx #14
	lda #%11011111			; colonne 5
	jsr AyWrite
	lda VIA_ORB
	and #%11111000			; ligne 1 ; les autres bits (K7, imprimante) ne changent pas
	ora #1
	sta VIA_ORB
	ldx #4				; le temps que les signaux du clavier s'etablissent
fin_wait
	dex
	bne fin_wait
	lda VIA_ORB
	and #%00001000			; Z = 0 : ESC enfoncee
	rts
