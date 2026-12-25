@ECHO OFF
IF "%OSDK%"=="" GOTO ErCfg
CD /D "%~dp0"
CALL "%~dp0osdk_config.bat"
CALL %OSDK%\bin\execute.bat
GOTO End

:ErCfg
ECHO == ERREUR == La variable OSDK n'est pas definie
IF "%OSDKBRIEF%"=="" PAUSE

:End
