# Usabilidad — Ronda 2 (tras correcciones S1/S2)

Usar después de la ronda 1 documentada en `usability-protocol.md`. Objetivo: verificar que las fricciones graves ya no bloquean.

## Hallazgos tratados en código

| ID | Problema | Corrección |
| --- | --- | --- |
| S1-A | Demasiados iconos en la barra de **Hoy** al usar la app como persona | En modos Solo persona / Visita solo quedan Modo y Perfil |
| S1-B | Botón de toma de medicación poco visible | “Ya la tomé” a 56 px de alto y tipografía mayor |
| S1-C | Confirmación de email dejaba a la persona sin camino claro | Deep link `io.supabase.memoriaviva://login-callback/` + textos de ayuda |
| S2-A | Pantalla Hoy sobrecargada en la primera visita | Diálogo opcional “¿Pantalla más simple?” → modo Solo persona |
| S2-B | Llamar desde Ayuda no destacaba | Botón “Llamar ahora” más grande |
| S2-C | Código de vinculación difícil de teclear | Campo centrado, letra grande, CTA “Vincular ahora” |

## Participantes (mínimo)

- 2 personas usuarias (idealmente las mismas de la ronda 1)
- 2 cuidadores
- 1 pareja persona–cuidador para el deep link + vinculación

## Tareas de verificación (persona)

1. Tras registro, abrir el correo en el móvil y comprobar que **abre Memoria Viva** (no quedarse solo en el navegador).
2. En la primera entrada a Hoy, aceptar o rechazar el modo simple; si acepta, comprobar que solo ve ayuda / medicación / rutina / sesión.
3. Marcar **Ya la tomé** sin ayuda.
4. Pulsar **Pedir ayuda** → **Llamar ahora** (puede cancelar la llamada).

Éxito ronda 2: 1–4 sin pista del facilitador. Cualquier S1 residual se prioriza antes de una ronda 3.

## Tareas de verificación (cuidador)

1. Introducir el código de 8 caracteres (campo grande) y vincular.
2. Confirmar que ve avisos o el panel tras el vínculo.

## Registro

Usar **Perfil → Notas de usabilidad**. Etiquetar la sesión como `R2` en el código de participante (ej. `P1-R2`).
