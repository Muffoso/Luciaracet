@echo off
chcp 65001 >nul
rem Publicerar den senaste resultatlistan (docs/index.html) på GitHub Pages.
rem Bara filerna i docs commitas – andra ändringar i repot lämnas orörda.
cd /d "%~dp0"

if not exist "docs\index.html" (
  echo Hittar ingen docs\index.html. Räkna ut resultatet i index.html först.
  pause
  exit /b 1
)

git add -- docs/index.html docs/.nojekyll
git diff --cached --quiet -- docs/index.html docs/.nojekyll
if not errorlevel 1 (
  echo Inget nytt att publicera – den senaste resultatlistan är redan publicerad.
  goto url
)

for /f "usebackq tokens=*" %%t in (`powershell -NoProfile -Command "Get-Date -Format 'yyyy-MM-dd HH:mm'"`) do set NU=%%t
git commit -m "Publicera resultatlista %NU%" -- docs/index.html docs/.nojekyll
if errorlevel 1 (
  echo Commit misslyckades.
  pause
  exit /b 1
)

git push
if errorlevel 1 (
  echo.
  echo Push misslyckades. Kontrollera nätverket och att du är inloggad mot GitHub.
  echo Om GitHub har nyare ändringar: kör "git pull --rebase" och sedan publicera.cmd igen.
  pause
  exit /b 1
)
echo.
echo Publicerat! Det kan ta en minut innan sidan är uppdaterad.

:url
for /f "usebackq tokens=*" %%u in (`powershell -NoProfile -Command "$r = git remote get-url origin; if ($r -match 'github\.com[:/]([^/]+)/(.+?)(\.git)?$') { 'https://' + $Matches[1].ToLower() + '.github.io/' + $Matches[2] + '/docs/' }"`) do set URL=%%u
if defined URL echo Resultatlistan: %URL%
pause
