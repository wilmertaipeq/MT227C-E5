# Guía de Git para el grupo (encargo E5)

La guía del curso revisa el historial de Git para ver la contribución individual. Cada integrante
debe subir **su propio trabajo con su propia cuenta**. No se crean commits a nombre de otra persona.

## Una sola vez (Wilmer)
1. Instalar Git: https://git-scm.com/download/win (opciones por defecto).
2. Crear una cuenta en github.com, si no se tiene.
3. Hacer doble clic en `crear_repositorio.bat` (dentro de `02_Proyecto`) y seguir las instrucciones.
4. En GitHub: Settings → Collaborators → Add people → agregar a los tres compañeros.

## Cada integrante
1. Instalar Git y aceptar la invitación de GitHub que llega al correo.
2. Clonar el repositorio:
   `git clone https://github.com/USUARIO/MT227C-E5.git`
3. Configurar su identidad (una vez):
   `git config --global user.name "Nombre Apellido"`
   `git config --global user.email "correo@ejemplo.com"`
4. Trabajar en **su subsección**: revisar el código y el texto, corregir, y escribir sus notas de defensa en
   `defensa/<apellido>.md`. Luego:
   `git pull`
   `git add .`
   `git commit -m "E5.x: qué hice (por ejemplo, revisé la deducción de Van Loan y corregí ...)"`
   `git push`

## Reparto
| Integrante | Subsección |
|---|---|
| Taipe Quispe, Wilmer Gianpier | Modelo propio, pruebas conocidas, E5.1 |
| Pacheco Rodriguez, Flor Arashely | E5.2 retardo, escenarios C1–C4 |
| Rojas Zelada, Elvis Janpieer | E5.3 Hewer y Q-learning |
| Zárate Manchay, Rosa Illari | E5.4 datos realistas, E5.5 seguridad |

## Reglas
- Mensajes de commit que digan qué se hizo de verdad.
- Antes de entregar, correr `run_all` y confirmar que el validador acepta `results.json`.
- No subir datos personales ni contraseñas.
