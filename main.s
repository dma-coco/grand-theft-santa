	.text
;
; Demo de Noel - Oric Atmos : programme principal
;
; Le deroulement de la demo est decrit dans demo.txt, compile par tools\gen_script.py en
; datas\script.s, et joue par l'interpreteur engine.s (une image a la fois).
; Les effets sont en assembleur xa : IRQ 50 Hz + musique AY + bruitages (irq.s, music.s,
; sfx.s), neige (snow.s), lettres (letters.s), personnages (santa.s, mere.s), bulles
; (bubble.s), effets d'ecran (screen.s).
;
; La demo est entierement en assembleur : il n'y a plus de C. Le demarrage d'OSDK (header.s,
; en $400) saute ici, en _main. La pile du C n'est pas reservee (osdk_config.bat passe
; -DOSDK_CUSTOM_STACK a l'assembleur), ce qui economise 256 octets plus l'alignement de page.
; Les routines ecrites "a la C" (parametres en (sp),y) sont toujours appelees par CallC
; (engine.s), qui fait pointer sp sur ses propres parametres : la pile n'a jamais servi.
;
; Organisation du temps :
;   - l'IRQ (irq.s) tombe 50 fois par seconde et joue la musique et les bruitages, quoi que
;     fasse le programme principal ;
;   - la boucle ci-dessous attend chaque IRQ (VSync) puis execute UNE image du script.
;     Une image dispose d'environ 20000 cycles du 6502 a 1 MHz : si ScriptFrame en prend
;     plus, l'image suivante est sautee (la demo ralentit, la musique non).
;
; Organisation de la memoire (detail : README.md, et python tools\carte_memoire.py)
;   $0400-$77FF  programme (code + donnees compressees), tools\check_mem.py verifie la limite
;                (la cassette charge aussi $7800-$7A79 : demarrage.s et les polices, qui servent au
;                debut seulement, avant que la copie de l'image ne les ecrase)
;   $7800-$973F  copie de l'image en cours (IMAGE_BUF)... ou, une fois l'image affichee, les
;                sprites decompresses a la demande (Pere/Mere Noel, lutins, lettres + logos) ;
;                dans sa fin : sauvegarde du decor sous la Mere Noel en $9300 (MERE_SAVE, apres
;                les figures du Pere et de la Mere Noel, qui finissent en $92C9) et fin de la
;                sauvegarde d'une grande bulle en $9400 (BUBBLE_SAVE2) : jamais en meme temps
;                (gen_script refuse une grande bulle quand la Mere Noel est a l'ecran)
;   $9740-$97BF  retour au BASIC par ESC (RESET_BUF : ResetCode, demarrage.s) 
;   $97C0-$97FE  corrections du coucher de soleil (SUN_FIX : datas\soleil_data.s)
;   $9800-$98FF  caracteres 0 a 31 : n'existent pas (ce sont des attributs), inutilises
;   $9900-$9BFF  jeu de caracteres 32-127 (police des bulles et du texte defilant)
;   $9C00-$9FFF  sauvegarde du decor sous une bulle (jeu de caracteres alternatif, inutilise)
;   $A000-$BF3F  ecran HIRES (200 lignes de 40 octets), $BF68-$BFDF : 3 lignes de texte
;
; Les tampons qui servent pendant la demo n'ont pas de place a eux : ils prennent celle de
; donnees compressees qui ne serviront plus (elles ne sont lues qu'a leur decompression) :
;   SANTA_SAVE   decor sous le Pere Noel (19 x 80 octets)  a la place de fond_solo compresse
;                (lu une seule fois, au premier "charger fond_solo")
;   DECOR_FRAMES figures des lutins sur decor (7 x 315)     a la place de fond_mere compresse
;                (lu une seule fois, au tableau 2)
; Le Pere et la Mere Noel compresses et l'intro (lettres + logos) restent disponibles : ils
; reviennent aux ecrans 4 et 5.
; tools\gen_script.py refuse un script qui aurait encore besoin d'une donnee dont la place a ete
; reprise, et tools\check_mem.py verifie a chaque compilation que chaque tampon y tient.
;
#define IMAGE_BUF	$7800		; copie de l'image : 8000 octets, alignee sur une page
#define BUBBLE_SAVE2	$9400		; suite de la sauvegarde d'une bulle (IMAGE_BUF + $1C00)
#define SANTA_SAVE	_FondSolo
#define MERE_SAVE	$9300		; 11 x 81 = 891 octets, jusqu'a $967A (dans la fin de la copie)
#define DECOR_FRAMES	_FondMere
#define RESET_BUF	$9740		; retour au BASIC (ResetCode, demarrage.s), jusqu'a $97BF au plus
#define SUN_FIX		$97C0		; corrections du coucher de soleil : lignes, colonnes, valeurs
#define SUN_FIXES	21		; leur nombre (le meme dans tools\gen_fond_mere.py)

; La ROM ne sert plus qu'au chargement de la cassette, a la lecture de sa police ($FC78, par
; FontInit) et au vecteur d'interruption ($FFFE, qui pointe directement sur $0244 en RAM).
;

; header.s d'OSDK initialise le pointeur de pile C avec osdk_stack : sans pile C, on le fait
; pointer dans la ROM. Rien n'y ecrit (verifie dans l'emulateur), et une ecriture y serait sans effet.
osdk_stack = $C000

_main
	jsr _ScriptInit			; debut du script, police, lignes de texte
	jsr _IrqInstall			; a partir d'ici, l'IRQ 50 Hz tourne (musique, sons)
					; (le passage en HIRES se fait a la fin du premier affichage)
main_loop				; la demo ne se termine jamais : la commande "fin" fige le script
					; (ESC rend alors la main au BASIC : r_fin, irq.s)
	jsr _VSync			; attend le debut de l'image suivante
	jsr _ScriptFrame		; une image du script (engine.s)
	jmp main_loop
