<<<<<<< HEAD
$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot
Remove-Item -Force -ErrorAction SilentlyContinue '.\dist\NEON-SNAKE.exe'
=======
$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot
Remove-Item -Force -ErrorAction SilentlyContinue '.\dist\NEON-SNAKE.exe'
>>>>>>> 2e6a3a7cd4d1f3ef72d7b66d0028993410c23431
py -m PyInstaller --noconfirm --clean --onefile --name NEON-SNAKE --icon 'snake-icon.ico' --add-data 'index.html;.' --add-data 'ads.mp4;.' launcher.py