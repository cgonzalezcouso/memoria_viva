# Memoria Viva

**Aplicación multiplataforma de estimulación cognitiva, rutinas diarias y acompañamiento familiar.**

[![Flutter](https://img.shields.io/badge/Flutter-Dart-02569B?logo=flutter&logoColor=white)](https://flutter.dev)
[![Supabase](https://img.shields.io/badge/Backend-Supabase-3ECF8E?logo=supabase&logoColor=white)](https://supabase.com)
[![PostgreSQL](https://img.shields.io/badge/DB-PostgreSQL-4169E1?logo=postgresql&logoColor=white)](https://www.postgresql.org)
[![Security](https://img.shields.io/badge/Security-RLS%20%2B%20App%20Lock-0f766e)](#seguridad-y-privacidad)
[![Estado](https://img.shields.io/badge/Estado-Portfolio%20activo-334155)](#estado-del-proyecto)

> Caso de estudio de producto accesible con backend real: roles, vinculación segura, auditoría y datos sensibles del día a día (rutinas, medicación, familia), sin dejar la seguridad solo en la interfaz.

**Autor:** [Cristian González Couso](https://github.com/cgonzalezcouso) · [Portfolio](https://cristian-gonzalez-portfolio.vercel.app/) · [Repositorio](https://github.com/cgonzalezcouso/memoria_viva)

---

## Resumen

Memoria Viva ayuda a personas con deterioro cognitivo y a su entorno de apoyo a:

- entrenar capacidades cognitivas con ejercicios guiados y una **sesión diaria sugerida**,
- organizar el día (rutina, medicación, citas, hidratación, ánimo, sueño y encargos),
- compartir progreso, avisos y recuerdos de forma controlada entre **persona** y **cuidador**.

El producto prioriza lectura clara, controles grandes y preferencias de accesibilidad. Incluye modos de pantalla que reducen la carga cognitiva o ocultan datos sensibles durante una visita. El backend aplica **control de acceso por roles**, **vinculación segura**, **confirmación de email**, **Storage privado** y **auditoría** de acciones relevantes.

---

## Destacados para revisión técnica

| Área | Enfoque |
| --- | --- |
| **Producto** | Dos roles reales (`persona` / `cuidador`), pantalla Hoy adaptable y estimulación con dificultad sugerida |
| **Accesibilidad** | Contraste, tipografía, TTS, háptica, modos “solo persona” y “visita” |
| **Seguridad** | RLS en PostgreSQL, códigos de vínculo de un solo uso, PIN/biometría, Edge Functions fail-closed |
| **Datos familiares** | Álbum en Storage privado con URLs firmadas; chat y cuidados acotados por vínculo |
| **Calidad** | Reglas de dominio en servicios Dart testeables (sesión, dificultad, avisos, adherencia, rutas de foto) |
| **Release / CI** | Keystore externo + workflow de AAB para Play App Signing |
| **Auth móvil** | Confirmación de email con deep link PKCE hacia la app |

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
- Hub con **tres niveles** (suave, medio, intenso).
- **Sesión de hoy**: propone una sola actividad (no practicada o de peor resultado) para reducir decisiones.
- **Dificultad adaptativa**: con las tres últimas sesiones sugiere bajar el nivel si la media queda por debajo de 45, o subirlo si supera 85; el cambio requiere confirmación.
- Ejercicios de memoria, atención, orientación, categorías, secuencias, cálculo, emociones, lenguaje y temas cotidianos (música, familia, naturaleza, cocina, refranes).
- Informe semanal (visualización, PDF y correo) y **resumen del día en PDF**.

### Día a día
- Pantalla **Hoy** como hub: sesión, ánimo, hidratación, citas, notas y accesos al resto.
- **Tres modos de inicio**: completo, solo persona (ayuda, medicación, rutina y sesión) y visita (álbum, sesión y notas, sin medicación).
- Rutina con **plantillas semanales** que generan las tareas del día.
- Medicación con recordatorio, confirmación de toma (tomada / omitida) e historial.
- Citas, notas del día, hidratación, estado de ánimo, sueño y encargos compartidos.
- **Avisos** al entorno (toma vencida, rutina atrasada, cita próxima), deduplicados por día.
- **Adherencia de 7 días**, widget de Android (próxima toma + contacto de ayuda) y copia de seguridad JSON exportable.

### Acompañamiento familiar
- **Álbum de recuerdos** (foto, nombre y relato) en Supabase Storage **privado**, con URLs firmadas para persona o cuidadores vinculados.
- **Chat familiar** de mensajes cortos (máximo 400 caracteres).
- **Botón de ayuda** con contactos y llamada directa; uno puede ser el principal.
- Personalización de cuidados desde el cuidador vinculado y panel de seguimiento.

### Roles persona / cuidador
- Registro e inicio de sesión con roles diferenciados y **confirmación de email** (sin sesión hasta activar la cuenta; reenvío desde login/registro).
- Vinculación con **código temporal de un solo uso** (no se comparte el UUID).
- Máximo de **3 cuidadores** por persona; revocación desde ambas partes.

### Accesibilidad
- Alto contraste, tamaño de texto, negrita, reducción de movimiento.
- Lectura en voz alta (TTS), alertas visuales, feedback háptico y notificaciones silenciosas.
- UI orientada a botones grandes y jerarquía visual clara.

### Investigación de usabilidad
- Protocolo ronda 1: [`docs/usability-protocol.md`](docs/usability-protocol.md).
- Correcciones S1/S2 y verificación: [`docs/usability-round-2.md`](docs/usability-round-2.md).
- Pantalla **Notas de usabilidad** (Perfil) para registrar tarea, resultado, severidad S1–S3 y exportar observaciones.

---

## Seguridad y privacidad

| Capacidad | Detalle |
| --- | --- |
| **Row Level Security (RLS)** | Políticas en PostgreSQL para perfiles, vínculos, sesiones, rutinas, medicación, cuidados e informes |
| **Autorización centralizada** | `can_manage_patient`: solo la persona o un cuidador con vínculo activo |
| **Vinculación segura** | Códigos de 8 caracteres, 30 min, un solo uso; se invalidan al generar otro o al cerrar sesión |
| **Confirmación de email** | Registro sin sesión hasta confirmar; reenvío OTP desde la app |
| **Autorización de informes** | Edge Function: solo persona o cuidador vinculado; rate limit por usuario/hora |
| **Auditoría** | Eventos de vínculo, código e informe enviado |
| **Bloqueo de app** | PIN (4–6 dígitos) + biometría; umbral al salir / 1 min / 5 min |
| **Almacenamiento seguro** | Hash del PIN en `flutter_secure_storage`; el PIN no viaja al backend |
| **Álbum privado** | Bucket sin lectura anónima; URLs firmadas de corta duración |
| **Edge Functions** | Cron fail-closed con secreto; CORS restringido; escape HTML en emails |
| **Higiene de dispositivo** | Backup Android restringido; minify/shrink en release |
| **Firma de release** | Keystore fuera del repositorio (`tooling/create_release_keystore.ps1`) |
| **Deep link Auth** | `io.supabase.memoriaviva://login-callback/` (PKCE); el correo abre la app |
| **CI Play App Signing** | Workflow que genera el AAB con la upload key (`.github/workflows/android-release.yml`) |
| **Portapapeles** | El código de vinculación se borra a los 60 segundos |

Checklist operativo de Auth/Storage/Advisors: [`docs/supabase-hardening-checklist.md`](docs/supabase-hardening-checklist.md).

---

## Qué demuestra el proyecto

Cada bloque responde a un problema de producto o de datos sensibles, con la regla de acceso en servidor y no solo en la UI.

### Menos decisiones, menos datos a la vista
La pantalla de inicio no muestra el mismo menú a todo el mundo. El modo **solo persona** deja lo imprescindible; el modo **visita** oculta medicación. La sesión cognitiva propone una actividad con motivo, y la dificultad adaptativa es una sugerencia que hay que aceptar.

### Cuidado compartido con límite de acceso
Persona y cuidador comparten rutina, tomas, citas, notas, encargos, ánimo, sueño, chat y álbum bajo la misma regla de vínculo. Las fotos viven en un bucket privado con límite de tamaño y tipos MIME; leer, subir o borrar exige `can_manage_patient` sobre la carpeta del paciente.

### Seguridad operativa, no solo de esquema
Además de RLS: códigos de vínculo sin UUID, informes autorizados en Edge Function, cron cerrado sin secreto, PIN solo en dispositivo, confirmación de email y auditoría de eventos sensibles. La firma de release y los secretos de Auth/Storage quedan fuera de Git.

### Lógica de dominio testeada
Servicios puros con pruebas unitarias:

- planificación de la sesión del día,
- sugerencia de dificultad,
- avisos (toma, rutina, cita) y deduplicación,
- agregación de adherencia,
- resolución de rutas/URLs del álbum familiar.

---

## Arquitectura

```text
┌─────────────────────────────┐
│  Flutter (Android / iOS)    │
│  Riverpod · GoRouter · UI   │
└──────────────┬──────────────┘
               │ Auth + PostgREST + Storage + Functions
┌──────────────▼──────────────┐
│  Supabase                    │
│  Auth (email confirm)        │
│  PostgreSQL + RLS            │
│  Storage privado (álbum)     │
│  Edge Functions (Deno)       │
│  Secrets (CRON, Resend…)     │
└──────────────────────────────┘
```

**Decisiones relevantes:**
- Cliente Flutter con Riverpod y GoRouter.
- Seguridad en **RLS y RPCs `SECURITY DEFINER`**, no solo en la UI.
- Roles `persona` / `cuidador` en PostgreSQL, con protección frente a escalada de rol.
- Edge Functions para correo e informes; Storage privado con URLs firmadas.
- Reglas de dominio en Dart separadas de la UI para probar sin dispositivo.
- Modo local / invitado sin backend; widget Android limitado a toma pendiente y ayuda.

Migraciones en `supabase/migrations/`. Functions en `supabase/functions/`.

---

## Stack tecnológico

| Capa | Tecnología |
| --- | --- |
| App | Flutter, Dart, Riverpod, GoRouter |
| Accesibilidad / dispositivo | `flutter_tts`, notificaciones locales, `local_auth`, `flutter_secure_storage`, `home_widget` |
| Informes | PDF semanal y del día (`pdf` / `printing`) + Edge Function |
| Copia de seguridad / usabilidad | Exportación compartible (`share_plus`) |
| Archivos | Supabase Storage privado + URLs firmadas |
| Backend | Supabase Auth, PostgreSQL, Row Level Security |
| Serverless | Supabase Edge Functions (Deno / TypeScript) |
| Email | Resend (secretos del proyecto) |

---

## Estructura del repositorio

```text
lib/
  config/           # Entorno y cliente Supabase
  core/             # Modelos, providers, servicios, router, tema
  features/         # Auth, Hoy, estimulación, asistencia, ajustes
  shared/           # Widgets y utilidades compartidas
supabase/
  migrations/       # Esquema, RLS, RPCs, día a día, Storage, auditoría
  functions/        # send-weekly-report, cron-weekly-reports
android/ ios/ web/  # Nativos (widget Android + firma release)
test/               # Dominio: sesión, dificultad, avisos, fotos, adherencia
docs/               # Capturas, usabilidad R1/R2, deep link, Play Signing, checklist
.github/workflows/  # Android release AAB (upload key)
tooling/            # Keystore + SQL de Storage privado
```

---

## Cómo ejecutar (desarrollo)

Requisitos: Flutter SDK. Supabase es opcional (hay modo local).

```bash
flutter pub get
flutter run
```

Conexión remota: `supabase.local.json` (plantilla `supabase.local.json.example`), `--dart-define` o la pantalla de configuración de la app.

```bash
supabase functions deploy send-weekly-report
supabase functions deploy cron-weekly-reports
```

Firma de release Android (opcional, fuera de Git):

```powershell
powershell -ExecutionPolicy Bypass -File tooling/create_release_keystore.ps1
```

> No subas service role keys, `key.properties` ni el `.jks`. La clave `anon` es pública por diseño; la protección depende de RLS, Storage y Functions.

---

## Estado del proyecto

**Portfolio en desarrollo activo.** Documenta capacidades implementadas en código. No es una solución clínica certificada ni una app publicada en stores.

**Cerrado en código reciente:** firma Android + CI de AAB (Play App Signing), deep link de confirmación de email, álbum privado con URLs firmadas, correcciones S1/S2 de usabilidad y protocolo de **ronda 2**.

**Pendiente operativo (requiere tu sesión en el dashboard):**

1. Pegar y ejecutar `tooling/apply_private_storage.sql` en el [SQL Editor](https://supabase.com/dashboard/project/lstevooxegofrvlurosn/sql/new).
2. Auth → Confirm email + Redirect URL `io.supabase.memoriaviva://login-callback/`.
3. Secretos de GitHub Actions del keystore (ver `docs/play-app-signing.md`).
4. Sesiones de usabilidad ronda 2 (`docs/usability-round-2.md`).

---

## Enlaces

- [Portfolio / caso de estudio](https://cristian-gonzalez-portfolio.vercel.app/)
- [Repositorio](https://github.com/cgonzalezcouso/memoria_viva)
- [Autor en GitHub](https://github.com/cgonzalezcouso)

---

*Memoria Viva es un proyecto tecnológico de apoyo y organización. No sustituye la valoración ni el seguimiento de profesionales sanitarios.*
