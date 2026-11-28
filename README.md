# Memoria Viva

**Aplicación multiplataforma de estimulación cognitiva, rutinas diarias y acompañamiento familiar.**

[![Flutter](https://img.shields.io/badge/Flutter-Dart-02569B?logo=flutter&logoColor=white)](https://flutter.dev)
[![Supabase](https://img.shields.io/badge/Backend-Supabase-3ECF8E?logo=supabase&logoColor=white)](https://supabase.com)
[![PostgreSQL](https://img.shields.io/badge/DB-PostgreSQL-4169E1?logo=postgresql&logoColor=white)](https://www.postgresql.org)
[![Estado](https://img.shields.io/badge/Estado-En%20desarrollo-0f766e)](#estado-del-proyecto)

> Proyecto personal de portfolio. Combina producto orientado a accesibilidad con una capa de backend, permisos y seguridad pensada para datos sensibles del día a día (rutinas, medicación y vínculo familiar).

---

## Resumen

Memoria Viva ayuda a personas con deterioro cognitivo y a su entorno de apoyo a:

- entrenar capacidades cognitivas con ejercicios guiados y una sesión diaria sugerida,
- organizar el día (rutina, medicación, citas, hidratación, ánimo, sueño y encargos),
- compartir progreso, avisos y recuerdos de forma controlada entre **persona** y **cuidador**.

El producto prioriza lectura clara, controles grandes y preferencias de accesibilidad, con modos de pantalla que reducen la carga cognitiva o ocultan datos sensibles en una visita. En paralelo, el backend aplica **control de acceso por roles**, **vinculación segura** y **auditoría** de acciones relevantes.

**Autor:** [Cristian González Couso](https://github.com/cgonzalezcouso) · [Portfolio](https://cristian-gonzalez-portfolio.vercel.app/)

---

## Capturas

*Capturas reales en Android. Datos personales visibles se han ocultado para publicación.*

<table>
<tr>
<td align="center"><img src="docs/screenshots/inicio.png" width="220" alt="Pantalla principal"/><br/><b>Inicio</b></td>
<td align="center"><img src="docs/screenshots/estimulacion-cognitiva.png" width="220" alt="Estimulación cognitiva"/><br/><b>Estimulación cognitiva</b></td>
<td align="center"><img src="docs/screenshots/asistencia-rutinas.png" width="220" alt="Asistencia y rutinas"/><br/><b>Asistencia y rutinas</b></td>
</tr>
<tr>
<td align="center"><img src="docs/screenshots/accesibilidad.png" width="220" alt="Accesibilidad"/><br/><b>Accesibilidad</b></td>
<td align="center"><img src="docs/screenshots/perfil-cuidador.png" width="220" alt="Perfil de cuidador"/><br/><b>Perfil de cuidador</b></td>
<td align="center"><img src="docs/screenshots/panel-cuidador.png" width="220" alt="Panel del cuidador"/><br/><b>Panel del cuidador</b></td>
</tr>
<tr>
<td align="center"><img src="docs/screenshots/inicio-sesion.png" width="220" alt="Inicio de sesión"/><br/><b>Inicio de sesión</b></td>
</tr>
</table>

---

## Funcionalidades

### Estimulación cognitiva
- Hub de actividades con **tres niveles de dificultad** (suave, medio, intenso).
- **Sesión de hoy**: elige una sola actividad (la no practicada o la de peor resultado) para evitar que la persona tenga que decidir.
- **Dificultad adaptativa**: con las tres últimas sesiones, sugiere bajar de nivel si la media queda por debajo de 45, o subirlo si supera 85. La persona confirma el cambio.
- Ejercicios de memoria, atención, orientación, categorías, secuencias, cálculo, emociones, lenguaje y temas cotidianos (música, familia, naturaleza, cocina, refranes).
- Registro de sesiones cognitivas, **informe semanal** (visualización, PDF y envío) y **resumen del día en PDF**.

### Día a día
- Pantalla **Hoy** como punto de entrada: sesión, ánimo, hidratación, citas, notas y accesos al resto.
- **Tres modos de inicio**: completo, solo persona (ayuda, medicación, rutina y sesión) y visita (álbum, sesión y notas, sin medicación).
- Rutina con **plantillas semanales** que generan las tareas del día.
- Medicación con recordatorio, **confirmación de toma** (tomada / omitida) e historial.
- Citas (programada, asistida o aplazada), notas del día, hidratación, estado de ánimo, sueño y lista compartida de encargos.
- **Avisos** al entorno cuando falta una toma, la rutina va atrasada por la tarde o hay una cita próxima. Cada aviso se deduplica por día.
- **Adherencia de 7 días**: tomas, rutina y sesiones en un solo historial.
- **Widget de Android** con la próxima toma pendiente y el contacto de ayuda.
- **Copia de seguridad** exportable (JSON) de cuidados, citas, notas, álbum, encargos, mensajes, ánimo y sueño.

### Acompañamiento familiar
- **Álbum de recuerdos** (foto, nombre y relato) en Supabase Storage, con lectura pública del archivo y escritura solo de persona o cuidadores vinculados.
- **Chat familiar** de mensajes cortos (máximo 400 caracteres) entre la persona y quienes están vinculados.
- **Botón de ayuda**: contactos con llamada directa; uno puede marcarse como principal.
- Personalización de cuidados desde el perfil de cuidador vinculado.
- Notificaciones locales y almacenamiento local cuando no hay sesión remota.

### Roles persona / cuidador
- Registro e inicio de sesión con roles diferenciados.
- Vinculación segura mediante **código temporal de un solo uso** (no se comparte el UUID del perfil).
- Máximo de **3 cuidadores** por persona, con posibilidad de **revocar vínculos** desde ambas partes.
- Panel del cuidador para seguir progreso, rutinas e informes de la persona activa.

### Accesibilidad
- Alto contraste, tamaño de texto, negrita, reducción de movimiento.
- Lectura en voz alta (TTS), alertas visuales, feedback háptico y notificaciones silenciosas.
- UI orientada a botones grandes y jerarquía visual clara.

### Seguridad y privacidad (implementado)
| Capacidad | Detalle |
| --- | --- |
| **Row Level Security (RLS)** | Políticas en PostgreSQL/Supabase para perfiles, vínculos, sesiones, rutinas, medicación e informes |
| **Vinculación segura** | Códigos de 8 caracteres, caducidad corta (30 min), un solo uso; se invalidan al generar otro o al cerrar sesión |
| **Autorización de informes** | Edge Function que solo envía correo si el usuario es la persona o un cuidador vinculado |
| **Rate limiting** | Límite de envíos de informe por usuario y hora |
| **Gestión de vínculos** | Alta/baja de cuidadores con reglas en base de datos |
| **Auditoría** | Registro de eventos: vínculo creado/eliminado, código generado, códigos invalidados, informe enviado |
| **Bloqueo de app** | PIN (4–6 dígitos) + biometría opcional; umbral al salir / 1 min / 5 min |
| **Almacenamiento seguro** | Hash del PIN en `flutter_secure_storage`; sin enviar el PIN al backend |
| **Higiene de dispositivo** | Backup Android deshabilitado + reglas de extracción; minify/shrink en release |
| **Edge Functions** | Cron con secreto obligatorio (fail-closed); CORS sin comodín `*`; escape HTML en emails |
| **Portapapeles** | El código de vinculación se borra del clipboard tras 60 segundos |
| **Datos del día a día** | Hidratación, ánimo, sueño, encargos, chat, citas y tomas con RLS vía `can_manage_patient` (la persona o un cuidador vinculado) |
| **Contraseñas** | Registro con mínimo de 8 caracteres; sin logs de autenticación en cliente |

---

## Qué demuestra el proyecto

Pensado para quien revise el código o el caso de estudio: cada bloque responde a un problema de producto o de datos sensibles, con la regla de acceso en servidor y no solo en la interfaz.

### Reducir decisiones y datos expuestos
La pantalla de inicio no muestra el mismo menú a todo el mundo. El modo **solo persona** deja lo imprescindible del día; el modo **visita** oculta medicación. La sesión cognitiva propone una actividad y explica por qué, y la dificultad adaptativa es una sugerencia que hay que aceptar.

### Cuidado compartido con límite de acceso
Persona y cuidador comparten rutina, tomas, citas, notas, encargos, ánimo, sueño, chat y álbum. La función `can_manage_patient` concentra la regla: el usuario autenticado es la persona o tiene un vínculo activo. Las fotos del álbum viven en un bucket con límite de tamaño y tipos MIME; subir, actualizar o borrar exige esa misma regla sobre la carpeta del paciente.

### Seguridad operativa, no solo de esquema
Además de RLS, el flujo de vinculación no expone el UUID: código corto, caducidad de 30 minutos, un solo uso e invalidación al generar otro o al cerrar sesión. Los informes salen por Edge Function solo si quien llama es la persona o un cuidador vinculado, con límite de envíos por hora. El cron semanal no arranca sin secreto. El PIN de bloqueo se guarda hasheado en el almacén seguro del dispositivo y no viaja al backend. Los eventos de vínculo, código e informe quedan en una tabla de auditoría.

### Lógica de dominio testeada
Las reglas que deciden el comportamiento diario están en servicios puros, con pruebas:

- planificación de la sesión del día,
- sugerencia de dificultad a partir de las últimas sesiones,
- generación de avisos (toma vencida, rutina incompleta, cita próxima) y su clave de deduplicación,
- agregación del historial de adherencia.

---

## Arquitectura

```text
┌─────────────────────────────┐
│  Flutter (Android / iOS)    │
│  Riverpod · GoRouter · UI   │
└──────────────┬──────────────┘
               │ Auth + PostgREST + Functions
┌──────────────▼──────────────┐
│  Supabase                    │
│  Auth · PostgreSQL + RLS     │
│  Storage (álbum familiar)    │
│  Edge Functions (Deno)       │
│  Secrets (CRON, Resend…)     │
└──────────────────────────────┘
```

**Decisiones relevantes:**
- **Cliente Flutter** con estado vía Riverpod y navegación con GoRouter.
- **Backend BaaS (Supabase)** para auth, datos y funciones serverless, con la seguridad real en **RLS y RPCs `SECURITY DEFINER`**, no solo en la UI.
- **Dos roles de producto** (`persona` / `cuidador`) modelados en PostgreSQL, con triggers que evitan escalada de privilegios por cambio de rol.
- **Edge Functions** para envío de informes y cron semanal, separando lógica sensible del cliente.
- **Reglas de dominio en Dart** (sesión del día, dificultad, avisos, adherencia) separadas de la UI para poder probarlas sin dispositivo.
- **Modo local / invitado** para usar la app sin backend configurado, con sincronización cuando hay sesión.
- **Widget nativo de Android** alimentado desde Flutter, limitado a la próxima toma y al contacto de ayuda.

Migraciones versionadas en `supabase/migrations/`. Funciones en `supabase/functions/`.

---

## Stack tecnológico

| Capa | Tecnología |
| --- | --- |
| App | Flutter, Dart, Riverpod, GoRouter |
| Accesibilidad / dispositivo | `flutter_tts`, notificaciones locales, `local_auth`, `flutter_secure_storage`, `home_widget` |
| Informes | PDF semanal y resumen del día (`pdf` / `printing`) + envío por Edge Function |
| Copia de seguridad | Exportación JSON compartible (`share_plus`) |
| Archivos | Supabase Storage (álbum familiar, políticas por vínculo) |
| Backend | Supabase Auth, PostgreSQL, Row Level Security |
| Serverless | Supabase Edge Functions (Deno/TypeScript) |
| Email | Resend (vía secretos del proyecto) |

---

## Estructura del repositorio

```text
lib/
  config/           # Entorno y cliente Supabase
  core/             # Modelos, providers, servicios, router, tema
  features/         # Auth, Hoy, estimulación, asistencia, ajustes
  shared/           # Widgets y utilidades compartidas
supabase/
  migrations/       # Esquema, RLS, RPCs, día a día y auditoría
  functions/        # send-weekly-report, cron-weekly-reports
android/ ios/ web/  # Proyectos nativos (widget Android incluido)
test/               # Planner, dificultad, avisos y adherencia
docs/screenshots/   # Capturas para documentación
```

---

## Cómo ejecutar (desarrollo)

Requisitos: Flutter SDK, cuenta Supabase (opcional para modo local).

```bash
flutter pub get
flutter run
```

Para conectar un proyecto Supabase en local, usa `supabase.local.json` (plantilla en `supabase.local.json.example`) o `--dart-define` / la pantalla de configuración de la app.

Las migraciones SQL se aplican con el CLI de Supabase o el SQL Editor del dashboard. Las Edge Functions se despliegan con:

```bash
supabase functions deploy send-weekly-report
supabase functions deploy cron-weekly-reports
```

> No subas service role keys ni secretos al repositorio. La clave `anon` es pública por diseño; la protección depende de RLS y de las Functions.

---

## Estado del proyecto

**En desarrollo activo.** Las capturas y este README documentan capacidades implementadas en código; el producto no se presenta como solución clínica certificada ni como app publicada en stores.

**Próximos focos posibles:** keystore de release definitivo, confirmación de email en Auth, pruebas de usabilidad con usuarios reales y endurecimientos adicionales según el plan de Supabase.

---

## Enlaces

- [Portfolio / caso de estudio](https://cristian-gonzalez-portfolio.vercel.app/)
- [Repositorio](https://github.com/cgonzalezcouso/memoria_viva)
- [Autor en GitHub](https://github.com/cgonzalezcouso)

---

*Memoria Viva es un proyecto tecnológico de apoyo y organización. No sustituye la valoración ni el seguimiento de profesionales sanitarios.*
