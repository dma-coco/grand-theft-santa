@ECHO OFF
IF "%OSDK%"=="" GOTO ErCfg
CD /D "%~dp0"
CALL "%~dp0osdk_config.bat"
::  Script de la demo (demo.txt) -> datas\script.s + datas\bubbles.s
python tools\gen_script.py "%OSDK%\Roms\basic11b.rom"
IF ERRORLEVEL 1 GOTO ErScript
CALL %OSDK%\bin\make.bat %OSDKFILE%
::  Le programme ne doit pas deborder sur la copie de l'image ($7800)
python tools\check_mem.py
GOTO End

:ErScript
ECHO == ERREUR == dans demo.txt (voir ci-dessus)
IF "%OSDKBRIEF%"=="" PAUSE
GOTO End

:ErCfg
ECHO == ERREUR == La variable OSDK n'est pas definie
IF "%OSDKBRIEF%"=="" PAUSE

:End
