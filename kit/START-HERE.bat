@echo off
rem PROGRAM 2 - build the ESET list that blocks the remote-access tools' WEBSITES.
rem Needs ESET installed. No administrator rights needed. Opens the window
rem (Run-BlockWebsitesGui.bat). Console fallback: Run-LolrmmUrlList.bat.
rem The path is captured before use so a folder such as "kit (1)" still works.
set "RAT_SELF=%~dp0Run-BlockWebsitesGui.bat"
if not exist "%RAT_SELF%" (
    echo Run-BlockWebsitesGui.bat is missing next to this file.
    pause
    exit /b 1
)
call "%RAT_SELF%" %*
