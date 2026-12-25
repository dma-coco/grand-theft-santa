@ECHO OFF
::
:: Prepare les donnees : images bin\*.bin (format Oric brut) -> datas\*.s, compresses par
:: tools\pack.py (decompresses par Unpack, unpack.s)
:: Relancer ce script quand une image de "images bin" change.
::
CD /D "%~dp0"
IF NOT EXIST datas\NUL MD datas

::  Fond solo (ecran HIRES 8000 octets, decompresse dans la copie de l'image $7800) ;
::  apres usage, sa place sert a la sauvegarde du decor sous le Pere Noel (main.s)
python tools\pack.py "images bin\FOND_SOLO.bin" datas\fond_solo.s _FondSolo

::  Fond de la Mere Noel (ecran HIRES 8000 octets) -> _FondMere
::  recodee (meme affichage) pour le coucher de soleil -> datas\fond_mere.bin
python tools\gen_fond_mere.py
python tools\pack.py datas\fond_mere.bin datas\fond_mere.s _FondMere

::  Fond de la ville (tableau des lutins) -> _FondVille
python tools\pack.py "images bin\FOND_VILLE.bin" datas\fond_ville.s _FondVille

:: Lutins (RUN 1-6 et JUMP 1-3 de la 1re rangee) -> datas\lutins.s (tables) + datas\lutins.bin,
:: compresse -> datas\lutins_data.s (_LutinsData) : decompresse dans la copie de l'image ($7800)
:: a la premiere commande lutin
python tools\gen_lutins.py
python tools\pack.py datas\lutins.bin datas\lutins_data.s _LutinsData --coupure 2205

:: Lettres NOEL 2026 extraites de la fonte (SPRITES_FONTE.bin) -> datas\letters.s
python tools\gen_letters.py

:: Logos de l'ouverture -> datas\logos.s ; lettres + logos = intro, compressee -> datas\intro_data.s
:: (_IntroData) : decompressee dans la copie de l'image ($7800) a la premiere commande lettre / logo
python tools\gen_logos.py
COPY /B /Y datas\letters.bin + datas\logos.bin datas\intro.bin >NUL
python tools\pack.py datas\intro.bin datas\intro_data.s _IntroData

:: Pere Noel (marche 1-3 et attaque) -> datas\santa.s
python tools\gen_santa.py

:: (les bulles et le script sont generes par osdk_build.bat, depuis demo.txt)

:: Mere Noel qui marche (3 figures retournees en miroir) -> datas\mere.s
python tools\gen_mere.py

:: Pere Noel et Mere Noel, compresses chacun a part -> datas\santa_data.s (_SantaData) et
:: datas\mere_data.s (_MereData) : le moteur decompresse celui qui bouge
:: dans la copie de l'image ($7800) a la premiere commande santa / mere qui en a besoin
python tools\pack.py datas\santa.bin datas\santa_data.s _SantaData
python tools\pack.py datas\mere.bin datas\mere_data.s _MereData
GOTO :EOF
