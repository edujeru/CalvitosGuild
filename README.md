# CalvitosGuild

Addon de la hermandad **Calvitos** (cliente `_forever_`).

- Pestañas: Miembros, Profesiones, Encargos (con histórico), Mazmorras, Ranking, Sugerencias, Raids, Chat y Banco de la hermandad.
- Ruleta de casino del grupo, avisos de subida de nivel y de muertes por caída, frase de entrada y bienvenida.

Escribe `/cg ayuda` en el juego para ver los comandos.

Todo el funcionamiento está descrito en [FUNCIONAL.md](FUNCIONAL.md). Hay que mantenerlo al día con cada cambio.

## Publicar una versión

1. Sube `## Version` en `CalvitosGuild.toc`, añade los cambios a `CHANGELOG.md` y actualiza `FUNCIONAL.md`.
2. Haz commit y push.
3. Crea y sube la etiqueta: `git tag v1.0.0` y `git push origin v1.0.0`.

GitHub Actions empaqueta el addon y lo sube a CurseForge automáticamente.
