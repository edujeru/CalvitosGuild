# CalvitosGuild

Addon de la hermandad **Calvitos** (cliente `_forever_`).

- Lista de miembros, profesiones de toda la hermandad, mazmorras y ranking por estadísticas.
- Tablón de encargos, ruleta del grupo, avisos de subida de nivel y de muertes por caída.
- Frase de entrada personalizada y mensaje de bienvenida.

Escribe `/cg ayuda` en el juego para ver los comandos.

## Publicar una versión

1. Sube `## Version` en `CalvitosGuild.toc` y añade los cambios a `CHANGELOG.md`.
2. Haz commit y push.
3. Crea y sube la etiqueta: `git tag v0.8.1` y `git push --tags`.

GitHub Actions empaqueta el addon y lo sube a CurseForge automáticamente.
