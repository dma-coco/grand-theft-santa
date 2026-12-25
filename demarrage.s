	.text
;
; Routines du demarrage : appelees une seule fois, par main.s, avant la premiere commande du script.
; Comme les polices (datas\fonts.s), ce fichier est place dans la copie de l'image ($7800...), que
; le premier "charger" ecrase : il ne prend pas de place dans le programme. Rien d'autre ne doit
; donc appeler ces routines ensuite. Il doit rester le dernier d'OSDKFILE (osdk_config.bat).
;

;
; void ScriptInit(void)
;
_ScriptInit
	lda #<_Script
	sta sc_rd+1
	lda #>_Script
	sta sc_rd+2
	lda #0
	sta sc_busy
	sta sc_snow
	; Les 3 lignes de texte sous l'image HIRES ($BF68-$BFDF) : que des attributs "papier blanc".
	ldx #119
	lda #$17
si_text
	sta $BF68,x
	dex
	bpl si_text
	; La police grasse (bulles et texte defilant) dans le jeu de caracteres $9800-$9BFF.
	; Le jeu alternatif $9C00-$9FFF, inutilise, sert a sauvegarder le decor sous la bulle.
	lda #255			; police de la ROM, en gras
	jmp FontSelect


;
; void IrqInstall(void)
;
_IrqInstall
	sei				; pas d'IRQ pendant qu'on change le vecteur
	jsr MusicInit			; AY au silence, morceau 0 pret

	lda IRQ_VECTOR			; vecteur de la ROM, rendu a la fin (ResetCode)
	sta rc_lo+1
	lda IRQ_VECTOR+1
	sta rc_hi+1
	lda #<IrqHandler
	sta IRQ_VECTOR
	lda #>IrqHandler
	sta IRQ_VECTOR+1

	lda #<19998			; periode = N+2 cycles
	sta VIA_T1LL
	lda #>19998
	sta VIA_T1LH

	lda VIA_ACR
	ora #$40			; timer 1 en mode continu
	sta VIA_ACR

	lda #$7F			; coupe toutes les sources d'IRQ du VIA...
	sta VIA_IER
	lda #$C0			; ...sauf le timer 1
	sta VIA_IER
	ldx #ResetEnd-ResetCode-1	; la routine de fin a sa place definitive
ii_copy
	lda ResetCode,x
	sta RESET_BUF,x
	dex
	bpl ii_copy
	ldx #SUN_FIXES*3-1		; et les corrections du coucher de soleil
ii_sun
	lda SunFixData,x
	sta SUN_FIX,x
	dex
	bpl ii_sun
	cli				; c'est parti : IrqHandler sera appele 50 fois par seconde
	rts


;
; ResetCode : ESC a la fin de la demo (r_fin, irq.s) -> retour au BASIC.
; IrqInstall la copie en RESET_BUF ($9740, libre pendant toute la demo) : elle ne prend pas de
; place dans le programme. Elle doit donc rester relogeable (branchements seulement) et tenir en
; 128 octets.
; C'est le reset simple, celui du bouton sous l'Atmos : la ROM y entre par son vecteur NMI. Le reset
; a froid ($FFFC) relancait un chargement ("Searching") sur un Atmos equipe d'un LOCI. Mais ce reset-la
; ne remet ni le vecteur d'IRQ, ni l'ecran, ni le programme BASIC : on le fait avant.
; (appelee IRQ coupee)
;
ResetCode
	jsr EscKey			; on attend que la touche soit relachee, sinon le BASIC la lirait
	bne ResetCode
	lda #$7F			; plus d'IRQ : la ROM remet la sienne
	sta VIA_IER
	jsr MusicInit			; AY au silence
rc_lo
	lda #0				; vecteur d'IRQ de la ROM (lu par IrqInstall)
	sta IRQ_VECTOR
rc_hi
	lda #0
	sta IRQ_VECTOR+1
	ldx #0				; ecran TEXT vide : $BB80-$BFDF
	lda #32
rc_cls
	sta $BB80,x
	sta $BC80,x
	sta $BD80,x
	sta $BE80,x
	sta $BEE0,x
	inx
	bne rc_cls
	stx $0500			; programme BASIC vide (la demo occupait sa place)
	stx $0501
	stx $0502
	cli				; (le BASIC a besoin de son IRQ : clavier)
	jmp ($FFFA)			; vecteur NMI de la ROM (Atmos et Oric-1)
ResetEnd
