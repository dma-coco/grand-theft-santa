"""Adresses de la memoire de la demo, communes aux outils (les memes que les #define de main.s).

  IMAGE_BUF      $7800-$973F  copie de l'image ; les sprites y sont decompresses a la demande
  BUBBLE_SAVE2   $9400        suite de la sauvegarde d'une grande bulle, dans la fin de la copie
  PROGRAM_END    $7800        le programme (code + donnees) doit finir avant la copie

Les tampons SANTA_SAVE, MERE_SAVE et DECOR_FRAMES prennent la place de donnees compressees qui ne
servent plus (voir main.s) ; SAVE_IN dit lesquelles, et la taille qu'il leur faut.
"""

IMAGE_BUF = 0x7800
IMAGE_SIZE = 8000
IMAGE_END = IMAGE_BUF + IMAGE_SIZE          # $9740
BUBBLE_SAVE2 = IMAGE_BUF + 0x1C00           # $9400
PROGRAM_END = IMAGE_BUF

ELF_FRAME = 9 * 35
DECOR_FRAME_COUNT = 7                       # RUN 1-6 + JUMP 1

MERE_SAVE = 0x9300                          # decor sous la Mere Noel, dans la fin de la copie :
MERE_SAVE_SIZE = 11 * 81                    # les figures du Pere et de la Mere Noel doivent finir avant

# tampon -> (donnees compressees remplacees (fichier .pak de datas), taille du tampon)
SAVE_IN = {
    "SANTA_SAVE": ("fond_solo", 19 * 80),
    "DECOR_FRAMES": ("fond_mere", DECOR_FRAME_COUNT * ELF_FRAME),
}
