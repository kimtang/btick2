@echo off
setlocal EnableDelayedExpansion

set "IS_QCON=0"
for %%A in (%*) do (
    if /I "%%~A"=="qcon" set "IS_QCON=1"
)

if "!IS_QCON!"=="0" (
    q pm2.q %*
    exit /b !errorlevel!
)

set "TMPFILE=%TEMP%\qpm_qcon_%RANDOM%_%RANDOM%.tmp"
q pm2.q %* -q > "!TMPFILE!"
set "RC=!errorlevel!"

set "TARGET="
if exist "!TMPFILE!" (
    for /f "usebackq delims=" %%L in ("!TMPFILE!") do (
        set "LINE=%%L"
        if "!LINE:~0,9!"=="PM2_QCON=" (
            set "TARGET=!LINE:~9!"
        ) else if not "!RC!"=="0" (
            echo !LINE!>&2
        )
    )
    del /q "!TMPFILE!" >nul 2>&1
)

if not "!RC!"=="0" exit /b !RC!
if "!TARGET!"=="" (
    echo ERROR ^(qpm.bat^): could not resolve qcon target>&2
    exit /b 1
)

echo Connecting via qcon !TARGET! ...
qcon !TARGET!
exit /b !errorlevel!
