@echo off
chcp 65001 >nul
cd /d "%~dp0"
echo === Crear el repositorio Git del encargo E5 ===
where git >nul 2>nul || (echo Git no esta instalado. Descargalo de https://git-scm.com/download/win, instalalo y vuelve a ejecutar este archivo. & pause & exit /b 1)
if exist .git (echo Ya existe un repositorio en esta carpeta. & pause & exit /b 0)
set /p NOMBRE=Tu nombre completo, por ejemplo Wilmer Taipe Quispe: 
set /p CORREO=Tu correo, el mismo de tu cuenta de GitHub: 
git init -b main
git config user.name "%NOMBRE%"
git config user.email "%CORREO%"
git add .
git commit -m "Version inicial del encargo E5 (generada con asistencia de IA; ver informe/anexo_IA_E5.tex)"
echo.
echo Ahora crea en github.com un repositorio PRIVADO y VACIO (sin README) llamado MT227C-E5.
set /p URL=Pega aqui su URL, por ejemplo https://github.com/usuario/MT227C-E5.git : 
git remote add origin %URL%
git push -u origin main
echo.
echo Listo. Agrega a tus companeros en GitHub: Settings, Collaborators, Add people.
pause
