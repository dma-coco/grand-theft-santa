# Grand Theft Santa — démo de Noël pour Oric Atmos

Une démo d'environ 5 min 30, en HIRES, avec musique AY : le Père Noël a mal tourné, la Mère Noël
et les lutins s'en mêlent. Elle est écrite entièrement en assembleur 6502 (xa) et construite avec
OSDK 2.0.

## Compiler

Il faut Windows, [OSDK](https://osdk.org) 2.0 avec la variable d'environnement `OSDK` qui pointe
sur son dossier, et Python 3 avec Pillow (`pip install pillow`).

1. `osdk_build.bat` compile la démo en `BUILD\SANTA.tap` ;
2. `osdk_makedata.bat` n'est à relancer avant que si une image de `images bin` a changé.

## Lancer la démo

Charger `BUILD\SANTA.tap` dans un émulateur Oric réglé sur **Atmos**, ou sur un vrai Atmos
(`CLOAD""`). À la fin, la touche **ESC** rend la main au BASIC.

Le déroulement (images, musiques, personnages, bulles, effets) est décrit dans **`demo.txt`**,
un script lisible que les outils Python compilent en données pour l'Oric.

## Dossiers

| Dossier | Contenu |
|---|---|
| `images bin` | images et planches de sprites au format Oric brut (écran HIRES de 8000 octets, ou rectangle `<L>x<H>`) |
| `musiques` | une partition par fichier (`<nom>.s`), appelée par `musique <nom>` dans le script |
| `polices` | polices de caractères (`<nom>.s`), appelées par `police <nom>` |
| `datas` | fichiers **générés** par les outils (ne pas les modifier à la main) |
| `tools` | les outils Python décrits ci-dessous |
| `BUILD` | résultat de la compilation : `SANTA.tap`, et les symboles (créé par `osdk_build.bat`, non suivi par git) |

## Chaîne de fabrication

```
images bin\*.bin ──► osdk_makedata.bat ──► datas\  (sprites, lettres, logos, images compressées)
                       (gen_fond_mere, gen_lutins, gen_letters, gen_logos, gen_santa, gen_mere + pack.py)

demo.txt ──────────► osdk_build.bat ─────► gen_script.py ──► datas\script.s, bubbles.s, songs.s, fonts.s
                                        ─► make OSDK (C + xa) ──► build\SANTA.tap
                                        ─► check_mem.py (le programme tient-il avant $7800 ? les tampons tiennent-ils ?)
```

- **`osdk_makedata.bat`** : à relancer quand une image ou une planche de `images bin` change.
- **`osdk_build.bat`** : à relancer après chaque modification de `demo.txt`, d'une musique, d'une police ou du code.

## Les outils Python (`tools\`)

Ils demandent Python 3 et Pillow (`PIL`).

### Le script de la démo

| Outil | Rôle | Lancé par |
|---|---|---|
| **`gen_script.py`** | Le compilateur du script. Lit `demo.txt` ligne par ligne, vérifie chaque commande (paramètres, noms d'images, de musiques, de logos, de lutins…) et la traduit en octets : un code de commande suivi de ses paramètres, dans `datas\script.s`. Il vérifie aussi que le script n'utilise pas la zone mémoire `$7800` après l'avoir écrasée (image, Père et Mère Noël, lutins, intro), et qu'il ne redemande pas une donnée compressée dont la place sert déjà de tampon (voir `main.s`), retire les accents des textes, calcule les tables de saut des lutins et, pour `lutin_chute`, la table du sol de l'image chargée (`ground_table` : premier octet non vide de chaque colonne, sous les pieds du lutin), **code les textes défilants sur 5 bits par caractère** (`pack_scroll` : les 30 caractères les plus fréquents dans la table `ScrollAlpha`, les autres en clair après un code d'échappement ; environ 35 % de place gagnée) et appelle les trois outils suivants. Toutes les erreurs sont affichées ensemble, avec leur numéro de ligne. | `osdk_build.bat` |
| **`gen_bubbles.py`** | Fabrique les bulles de texte (`datas\bubbles.s`) : taille du cadre, position de la pointe, centrage du texte, codes des caractères. Vérifie que la sauvegarde du décor sous la plus grande bulle tient dans la mémoire prévue (`$9C00`, puis `$9400`). | `gen_script.py` |
| **`gen_songs.py`** | Rassemble les partitions du dossier `musiques` dans `datas\songs.s`, avec l'enveloppe de chaque morceau (ligne `; enveloppe …`). Tous les morceaux du dossier sont gardés : d'abord ceux que le script appelle, dans l'ordre de leur premier appel (c'est leur numéro), puis les autres, prêts pour les tableaux suivants. | `gen_script.py` |
| **`gen_fonts.py`** | Rassemble les polices du dossier `polices` dans `datas\fonts.s` (seules celles que le script appelle). Indique aussi à `gen_script.py` quels caractères existent dans chaque police (pour passer les textes en majuscules si la police n'a pas de minuscules). | `gen_script.py` |

### Les images et les sprites

| Outil | Rôle | Lancé par |
|---|---|---|
| **`pack.py`** | Le compresseur de la démo, qui remplace FilePack d'OSDK : LZ à analyse optimale (le découpage qui coûte le moins de bits), longueurs en Elias-gamma. Environ 20 % plus petit que FilePack ; vérifie chaque résultat en le décompressant. `--coupure N` interdit les copies à cheval sur la position N, pour décompresser seulement le début d'un bloc (`UnpackPart`). Écrit `datas\<nom>.s` (et `.pak`). Le décompresseur 6502 est `unpack.s`. | `osdk_makedata.bat` |
| **`gen_santa.py`** | Découpe les figures du Père Noël (80 lignes chacune : marche 1 à 3, attaque au lance-flammes, et sa 2e position, vue de dos) dans la planche `SPRITE_PERE_MARCHE.bin`. Chaque figure est encadrée par les attributs qui rétablissent ses couleurs puis remettent blanc sur noir, et a une table de longueur de ses lignes. Écrit `datas\santa.s` (tables) et `datas\santa.bin` (dessins). | `osdk_makedata.bat` |
| **`gen_mere.py`** | Même chose pour la Mère Noël (`SPRITE_MERE_MARCHE_…bin`), avec en plus le **retournement en miroir** (pixels inversés, attributs recalculés) pour qu'elle marche vers la gauche. Écrit `datas\mere.s` et `datas\mere.bin`, et vérifie que la Mère Noël tient dans la copie, avant `$9300` (sa sauvegarde). `santa.bin` et `mere.bin` sont compressés chacun à part (`datas\santa_data.s`, `datas\mere_data.s`) : le moteur décompresse celui qui bouge, l'autre reste immobile à l'écran. | `osdk_makedata.bat` (après `gen_santa.py`) |
| **`gen_fond_mere.py`** | Prépare le fond de la Mère Noël pour le coucher de soleil : réécrit les octets d'une ligne sur deux (1 à 181) sans rien changer à l'affichage, pour que `r_sun` n'ait plus qu'à changer les couleurs des attributs (jaune et magenta -> rouge, cyan -> bleu). Produit `datas\fond_mere.bin` ; le fichier de `images bin` n'est pas modifié. Prépare aussi la fumée de la cigarette (2e figure prise dans l'image complète retouchée `…_SPRITE.bin`, colonnes 9 à 11, lignes 26 à 59) -> `datas\fumee_data.s`, et les octets que la règle du coucher de soleil ne sait pas traiter (21 au plus) -> `datas\soleil_data.s`. | `osdk_makedata.bat` |
| **`gen_lutins.py`** | Découpe les lutins (course 1 à 6, chute, et trois figures retournées vers la gauche pour l'écran 4 : debout, en l'air, réception) et les objets : cadeau vert et cadeau rouge dans la 2e planche `SPRITES_LUTINS.bin` ; traîneau de face (15 × 89) dans `SPRITES_TRAINEAU_FACE_…bin`. La pièce, les cadeaux 1 et 3 et le sucre d'orge, que le script n'utilise pas, sont en commentaire dans `OBJECTS` (310 octets gagnés). Vérifie que le tout tient dans la copie de l'image avant `$9400`. Extraction exacte, vidéo inverse comprise ; pour les lutins, le code couleur est collé au dessin (`tight`), pour qu'ils gardent leurs couleurs sur un décor. Écrit `datas\lutins.s` et `datas\lutins.bin`, compressé en `datas\lutins_data.s`. | `osdk_makedata.bat` |
| **`gen_letters.py`** | Extrait les lettres de « NOEL 2026 » de `SPRITES_FONTE.bin` (blocs de 25 lignes × 5 octets) et calcule le **profil** du haut de chaque lettre, qui sert à y poser la neige. Écrit `datas\letters.s` et `datas\letters.bin`. | `osdk_makedata.bat` |
| **`gen_logos.py`** | Prépare les logos de l'ouverture (`GRAND_THEFT_…`, `SANTA_…`). La taille de chacun est lue dans le nom du fichier (`_31x52`). Les attributs d'encre sont regroupés juste avant le premier pixel, pour le dessin avec masque. Écrit `datas\logos.s` et `datas\logos.bin`. Lettres + logos sont compressés ensemble en `datas\intro_data.s`. Pour ajouter un logo, il suffit d'une ligne dans la liste `LOGOS`. | `osdk_makedata.bat` (après `gen_letters.py`) |

### Vérification

| Outil | Rôle | Usage |
|---|---|---|
| **`check_mem.py`** | Après la compilation, lit `build\symbols` et vérifie que le programme se termine avant `$7800`, la copie de l'image. Vérifie aussi que chaque tampon pris sur des données qui ne servent plus (sauvegardes du Père et de la Mère Noël, figures des lutins sur décor) tient à leur place : si une image se compresse mieux après une retouche, la place peut devenir trop petite. Affiche la place restante (« reste N octets ») ou une erreur. | lancé par `osdk_build.bat` |
| **`memoire.py`** | Les adresses de la mémoire communes aux outils (copie de l'image `$7800`, fin de sauvegarde des bulles `$9400`, tampons et données qu'ils remplacent) : les mêmes que les `#define` en tête de `main.s`, à changer aux deux endroits ensemble. | importé par les autres outils |
| **`hires2png.py`** | Convertit un écran HIRES brut de 8000 octets en PNG, avec une grille optionnelle tous les 6 pixels et 8 lignes pour repérer les positions. Sa fonction `render` sert aux aperçus des autres outils. | `python tools\hires2png.py "images bin\X.bin" sortie.png [--grid]` |

Les outils d'extraction (`gen_santa.py`, `gen_mere.py`, `gen_lutins.py`, `gen_letters.py`)
acceptent aussi `--preview apercu.png` pour voir le résultat de leur découpage.

### Hors Python

- **`gen_snow_tables.ps1`** (PowerShell) : génère `snow_tables.s`, avec l'adresse de chaque ligne de l'écran, le masque d'un flocon pour chaque position, le balancement et la position de départ des 40 flocons. À relancer seulement pour changer le nombre de flocons : `powershell -File tools\gen_snow_tables.ps1`.

## Organisation de la mémoire

Relevée dans `build\symbols` (build du 24/12/2026). Les adresses du programme bougent à chaque
modification ; `BUILD\symbols` donne les adresses exactes après une compilation.

| Zone | Contenu |
|---|---|
| `$0000-$03FF` | page zéro, pile du 6502, page système (vecteurs, VIA en `$0300`). En page zéro, `$56-$61` (l'ancienne place du C) sert de pointeurs à `Unpack` et aux lutins sur décor |
| **`$0400-$77D4`** | **programme : code + données (le .tap)** ; plus de pile C (voir `main.s`). Trois tampons y prennent, en cours de démo, la place de données compressées qui ne servent plus (voir plus bas) |
| `$77D5-$77FF` | **libre (43 octets)**, `check_mem.py` affiche cette réserve |
| `$7800-$7AC3` (au démarrage) | les polices (`datas\fonts.s`, suivi de `datas\soleil_data.s` et `demarrage.s` (`ScriptInit` et `IrqInstall`, appelées une seule fois) et précédé d'octets de bourrage jusqu'à `$7800`) : chargées par la cassette avec le programme, copiées dans le jeu de caractères par la commande `police` au tout début, puis écrasées au premier `charger`. Elles ne prennent ainsi aucune place dans le programme |
| `$7800-$973F` | copie de l'image (`IMAGE_BUF`), ou un bloc décompressé à la demande : Père Noël (5760) ou Mère Noël (2592), lutins et objets (5249) ou intro, lettres + logos (3837). Dans sa fin : la sauvegarde du décor sous la Mère Noël en `$9300-$967A` (`MERE_SAVE`, juste après les figures décompressées, qui finissent avant) et la fin de sauvegarde des grandes bulles en `$9400-$96DF` (`BUBBLE_SAVE2`) : jamais en même temps. Pendant les lutins sur décor (`lutin_chute`), la copie reste intacte : elle sert à redessiner le décor derrière eux |
| `$9740-$97BF` | retour au BASIC par ESC (`ResetCode`, copiée ici au démarrage par `IrqInstall`) |
| `$97C0-$97FE` | `SUN_FIX` : corrections du coucher de soleil (21 × 3 octets, `datas\soleil_data.s`), copiées au démarrage |
| `$9800-$98FF` | caractères 0 à 31 : ils n'existent pas (ce sont des attributs), zone inutilisée |
| `$9900-$9BFF` | jeu de caractères 32-127 (police des bulles et du texte défilant) |
| `$9C00-$9FFF` | sauvegarde du décor sous une bulle (jeu de caractères alternatif, inutilisé) |
| `$A000-$BF3F` | écran HIRES |
| `$0DCC` | attribut 30 posé par `HiresMode` : la ligne 24 du mode texte, qui fait passer en HIRES ; invisible en HIRES |
| `$BF68-$BFDF` | les 3 lignes de texte sous l'image HIRES |
| `$C000-$FFFF` | ROM : ne sert plus qu'au chargement, à sa police (`$FC78`, lue par `FontInit`) et au vecteur IRQ (`$FFFE` → `$0244`) |

Toutes ces adresses sont définies à un seul endroit : les `#define` en tête de `main.s`
(`IMAGE_BUF`, `BUBBLE_SAVE2`, `SANTA_SAVE`, `MERE_SAVE`, `DECOR_FRAMES`) et, pour les outils,
`tools\memoire.py`.

### Les tampons pris sur les données qui ne servent plus

Une donnée compressée n'est lue qu'au moment de sa décompression. Ensuite, sa place dans le
programme est libre : les tampons dont la démo a besoin en cours de route s'y installent, au lieu
d'occuper de la mémoire au-dessus de la copie. C'est ce qui permet à la copie de commencer en
`$7800` au lieu de `$7000`, et au programme de gagner 2 Ko.

| Tampon | Taille | À la place de | Libre depuis |
|---|---|---|---|
| `SANTA_SAVE` : décor sous le Père Noël | 1520 (19 × 80) | `fond_solo` compressé (`$58AC`, 1818) | le premier `charger fond_solo`, au tout début |
| `DECOR_FRAMES` : figures des lutins sur décor | 2205 (7 × 315) | `fond_mere` compressé (`$5FC6`, 3889) | `charger fond_mere`, au tableau 2 |

La sauvegarde de la Mère Noël (`MERE_SAVE`, 891 octets) n'est pas dans le programme : elle est
dans la fin de la copie de l'image, en `$9300`, juste après le Père et la Mère Noël décompressés
(ils y sont toujours quand elle est à l'écran). Le Père et la Mère Noël compressés et l'intro
(lettres + logos) ne sont jamais réutilisés : ils reviennent aux écrans 4 et 5.

Deux garde-fous :
- `tools\gen_script.py` refuse un script qui redemanderait une de ces données après que sa place a
  été reprise (`charger fond_solo` après l'apparition du Père Noël, `charger fond_mere` après un
  `lutin_chute`), un `charger` ou une grande bulle pendant que la Mère Noël est à l'écran (sa
  sauvegarde est dans la copie) ;
- `tools\check_mem.py` vérifie à chaque compilation que chaque tampon tient à la place prévue : si
  une image retouchée se compresse mieux, la place peut devenir trop petite.

### Le programme, dans l'ordre d'`OSDKFILE`

Les lignes **en gras** sont des données qui ne servent qu'à un ou deux tableaux. Les images et
les blocs de sprites sont compressés par `tools\pack.py` et décompressés par `Unpack` (`unpack.s`).

| Adresse | Taille | Contenu |
|---|---|---|
| `$0400` | 21 | démarrage d'OSDK (`header.s`), qui saute en `_main` |
| `$0415` | 15 | `main.s` : boucle principale |
| `$0424` | 2212 | `engine.s` : interpréteur du script, texte défilant |
| `$0CC8` | 259 | `unpack.s` : décompresseur (`Unpack`, `UnpackPart`) |
| `$0DCB` | 83 | `irq.s` : IRQ 50 Hz, `HiresMode`, `VSync`, touche ESC (`r_fin`) |
| `$0E1E` | 498 | `music.s` : lecteur et table des notes |
| `$1010` | 290 | `sfx.s` : bruitages |
| `$1132` | 875 | `datas\songs.s` : les 5 morceaux (jingle, mrs_claus, elf_invasion, redemption, mission_passed) |
| `$149D` | 1425 | `snow_tables.s` : tables de la neige |
| `$1A2E` | 485 | `snow.s` |
| `$1C13` | 249 | `datas\letters.s` + `letters.s` |
| `$1D0C` | 660 | `datas\logos.s` + `logos.s` |
| **`$1FA0`** | **1630** | **`datas\intro_data.s` : lettres + logos compressés (tableau 1, écran 5, écran final)** |
| `$25FE` | 686 | `datas\santa.s` + `santa.s` (Père Noël, fonte des lettres) |
| `$28AC` | 1687 | `datas\bubbles.s` + `bubble.s` (bulles, polices) |
| `$2F43` | 276 | `datas\mere.s` + `mere.s` |
| **`$3057`** | **3345** | **`datas\santa_data.s` + `datas\mere_data.s` : Père Noël et Mère Noël compressés, chacun à part (tableau 1, écrans 4 et 5)** |
| `$3D68` | 2072 | `datas\lutins.s` + `lutins.s` (lutins opaques, et lutins sur décor) |
| **`$4580`** | **1911** | **`datas\lutins_data.s` : lutins et objets compressés (tableau 3, écran 4)** |
| `$4CF7` | 1145 | `screen.s` : affichages progressifs, fondus |
| `$5170` | 134 | `datas\fumee_data.s` + `fumee.s` : fumée de la cigarette (tableau 2) |
| `$51F6` | 1718 | `datas\script.s` : script, texte défilant codé sur 5 bits (`ScrollAlpha` + 542), tables de saut, table du sol de `fond_ville`, liste des images |
| **`$58AC`** | **1818** | **`datas\fond_solo.s` : fond du tableau 1, compressé ; ensuite `SANTA_SAVE`** |
| **`$5FC6`** | **3889** | **`datas\fond_mere.s` : fond du tableau 2, compressé ; ensuite `DECOR_FRAMES`** |
| **`$6EF7`** | **2270** | **`datas\fond_ville.s` : fond du tableau 3, compressé** |
| `$7800` | 476 | `datas\fonts.s` : police GTA, chargée dans la copie de l'image (voir plus haut) |
| `$79DC` | 63 | `datas\soleil_data.s` : corrections du coucher de soleil, copiées en `$97C0` |
| `$7A1B` | 169 | `demarrage.s` : `ScriptInit`, `IrqInstall`, `ResetCode`, au même endroit |

### Les routines majeures, dans l'ordre où la démo les appelle

| Adresse | Routine | Fichier | Quand |
|---|---|---|---|
| `$0415` | `main` | `main.s` | au démarrage |
| `$7A1B` | `ScriptInit` | `demarrage.s` | une fois |
| `$7A3C` | `IrqInstall` | `demarrage.s` | une fois |
| `$0DDB` | `IrqHandler` → `MusicPlay` `$0EAE`, `SfxPlay` `$1019` | `irq.s`, `music.s`, `sfx.s` | 50 fois par seconde |
| `$0DD2` | `VSync` | `irq.s` | à chaque image |
| `$045B` | `ScriptFrame` → `ScrollStep` `$0496` (`ScrGet` `$04E8`), `ElfStep` `$3EFA`, `Fetch` `$05A2`, `Run` `$0488`, `SnowUpdate` `$1A4D` | `engine.s`, `lutins.s`, `snow.s` | à chaque image |
| `$0CCC` / `$0CC9` | `Unpack` / `UnpackPart` | `unpack.s` | `charger`, première utilisation de chaque bloc compressé / figures des lutins sur décor |
| `$4CFD` / `$4EB4` | `ScrStep` / `FxLevel` | `screen.s` | `afficher`, `cls` / fondus |
| `$0DCC` | `HiresMode` | `irq.s` | à la fin de chaque affichage complet (`ScreenEnd`) ; la première fois, passe du mode texte du chargement au HIRES |
| `$1D75` | `LogoShow` | `logos.s` | tableau 1 |
| `$1C32` | `LetterDraw` | `letters.s` | tableau 1 |
| `$2629` / `$2768` | `SantaDraw` / `MeltColumn` | `santa.s` | tableau 1 |
| `$2B90` / `$2CC4` | `FontSelect` / `BubbleOpen` | `bubble.s` | `police` / tableau 1 |
| `$2F53` | `MereDraw` | `mere.s` | tableaux 1 et 2 |
| `$42C4` / `$431F` | `ElfFall` / `DecorPhys` | `lutins.s` | `lutin_chute` / chute et sol, à chaque image (tableau 3) |
| `$43DF` / `$4480` | `DecorDraw` / `DecorErase` | `lutins.s` | dessin d'un lutin sur décor, un par image (tableau 3) |
| `$41F2` | `DrawElf` | `lutins.s` | lutins opaques sur page noire (commandes `lutin`…) |
| `$0DF7` | `r_fin` | `irq.s` | à chaque image après la commande `fin` : la touche ESC rend la main au BASIC (reset simple, vecteur NMI : pas de rechargement avec un LOCI) |

## Le code assembleur, en bref

| Fichier | Rôle |
|---|---|
| `main.s` | boucle principale : attend chaque image puis joue une image du script (plus de C) |
| `unpack.s` | décompression des images et des blocs de sprites (format de `tools\pack.py`) |
| `engine.s` | interpréteur du script, texte défilant et son décodage 5 bits |
| `irq.s`, `music.s`, `sfx.s` | passage en HIRES, interruption 50 Hz, musique (canaux A et B), bruitages (canal C) |
| `fumee.s` | fumée de la cigarette de la Mère Noël (commande `fumee`), en arrière-plan |
| `snow.s`, `snow_tables.s` | neige qui tombe et s'accumule |
| `letters.s`, `logos.s` | lettres qui montent du sol, logos de l'ouverture |
| `santa.s`, `mere.s`, `lutins.s` | Père Noël (et fonte des lettres), Mère Noël, lutins et objets (opaques sur page noire, ou sur décor : `lutin_chute`) |
| `bubble.s` | bulles de texte et polices |
| `screen.s` | affichages progressifs, effacements, fondus, retouches de la copie de l'image |
