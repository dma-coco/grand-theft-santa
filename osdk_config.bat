@ECHO OFF
::
:: Parametres de compilation OSDK
::
:: chargement en $400 : les pages 4 a 7 (zone du BASIC) sont libres, le BASIC ne sert pas
SET OSDKADDR=$400
SET OSDKNAME=SANTA
SET OSDKTAPNAME=SANTA
:: optimisation du code genere par le compilateur C (macro splitter)
SET OSDKMACRO=-O
:: pas de pile C (la demo est tout en assembleur) : 256 octets de gagnes, voir main.s
SET OSDKXAPARAMS=-W -C -DOSDK_CUSTOM_STACK
SET OSDKFILE=main engine unpack irq music sfx datas\songs snow_tables snow datas\letters letters datas\logos logos datas\intro_data datas\santa santa datas\bubbles bubble datas\mere mere datas\santa_data datas\mere_data datas\lutins lutins datas\lutins_data screen datas\fumee_data fumee datas\script datas\fond_solo datas\fond_mere datas\fond_ville datas\fonts datas\soleil_data demarrage
