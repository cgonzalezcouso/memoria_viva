# Memoria Viva

**Aplicación multiplataforma de estimulación cognitiva, rutinas diarias y acompañamiento familiar.**

[![Flutter](https://img.shields.io/badge/Flutter-Dart-02569B?logo=flutter&logoColor=white)](https://flutter.dev)
[![Supabase](https://img.shields.io/badge/Backend-Supabase-3ECF8E?logo=supabase&logoColor=white)](https://supabase.com)
[![PostgreSQL](https://img.shields.io/badge/DB-PostgreSQL-4169E1?logo=postgresql&logoColor=white)](https://www.postgresql.org)
[![Security](https://img.shields.io/badge/Security-RLS%20%2B%20App%20Lock-0f766e)](#seguridad-y-privacidad)
[![Android](https://img.shields.io/badge/Android-Play%20internal%20testing-3DDC84?logo=android&logoColor=white)](#distribución-y-release)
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
| **Producto** | Dos roles (`persona` / `cuidador`), Hoy adaptable, sesión cognitiva sugerida y dificultad adaptativa |
| **Accesibilidad** | Contraste, tipografía, TTS, háptica, modos “solo persona” y “visita”, prompt de pantalla simple |
| **Seguridad** | RLS, códigos de vínculo de un solo uso, PIN/biometría, Edge Functions fail-closed, álbum privado |
| **Auth móvil** | Confirm email + deep link PKCE (`io.supabase.memoriaviva://login-callback/`) |
| **Release / CI** | Keystore PKCS12 fuera de Git, AAB firmado, workflow GitHub Actions, Play App Signing / prueba interna |
| **Calidad** | Dominio en servicios Dart con tests; protocolo de usabilidad R1/R2 y notas exportables |
| **Ops** | Migraciones SQL versionadas, Storage privado en producción, checklist de endurecimiento Supabase |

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
- **Sesión de hoy**: una sola actividad sugerida (no practicada o de peor resultado) para reducir decisiones.
- **Dificultad adaptativa**: con las tres últimas sesiones sugiere bajar el nivel si la media queda por debajo de 45, o subirlo si supera 85; el cambio requiere confirmación.
- Ejercicios de memoria, atención, orientación, categorías, secuencias, cálculo, emociones, lenguaje y temas cotidianos (música, familia, naturaleza, cocina, refranes).
- Informe semanal (visualización, PDF y correo) y **resumen del día en PDF**.

### Día a día
- Pantalla **Hoy** como hub: sesión, ánimo, hidratación, citas, notas y accesos al resto.
- **Tres modos de inicio**: completo, solo persona (ayuda, medicación, rutina y sesión) y visita (álbum, sesión y notas, sin medicación).
- **Prompt de primera visita**: ofrece activar el modo simple para reducir botones (hallazgo S2 de usabilidad).
- En modos compactos, la barra superior oculta acciones secundarias (PDF, backup, accesibilidad) para evitar sobrecarga (S1).
- Rutina con **plantillas semanales** que generan las tareas del día.
- Medicación con recordatorio, botón **Ya la tomé** ampliado, confirmación de toma e historial.
- Citas, notas del día, hidratación, estado de ánimo, sueño y encargos compartidos.
- **Avisos** al entorno (toma vencida, rutina atrasada, cita próxima), deduplicados por día.
- **Adherencia de 7 días**, **widget de Android** (próxima toma + contacto de ayuda) y copia de seguridad JSON exportable.

### Acompañamiento familiar
- **Álbum de recuerdos** (foto, nombre y relato) en Supabase Storage **privado**, con URLs firmadas.
- **Chat familiar** de mensajes cortos (máximo 400 caracteres).
- **Botón de ayuda** con contactos, llamada destacada (“Llamar ahora”) y mensajes rápidos.
- Personalización de cuidados desde el cuidador vinculado y panel de seguimiento.

### Roles persona / cuidador
- Registro e inicio de sesión con roles diferenciados.
- **Confirmación de email**: sin sesión hasta activar la cuenta; pantalla de espera y reenvío desde login/registro.
- **Deep link** de vuelta a la app tras confirmar el correo (Android + iOS + PKCE).
- Vinculación con **código temporal de un solo uso** (campo grande, 8 caracteres; no se comparte el UUID).
- Máximo de **3 cuidadores** por persona; revocación desde ambas partes.

### Accesibilidad
- Alto contraste, tamaño de texto, negrita, reducción de movimiento.
- Lectura en voz alta (TTS), alertas visuales, feedback háptico y notificaciones silenciosas.
- UI orientada a botones grandes y jerarquía visual clara.

### Investigación de usabilidad
- Protocolo ronda 1: [`docs/usability-protocol.md`](docs/usability-protocol.md).
- Correcciones S1/S2 y verificación: [`docs/usability-round-2.md`](docs/usability-round-2.md).
- Pantalla **Notas de usabilidad** (Perfil): tarea, resultado, severidad S1–S3 y exportación.

---

## Seguridad y privacidad

| Capacidad | Detalle |
| --- | --- |
| **Row Level Security (RLS)** | Políticas en PostgreSQL para perfiles, vínculos, sesiones, rutinas, medicación, cuidados e informes |
| **Autorización centralizada** | `can_manage_patient`: solo la persona o un cuidador con vínculo activo |
| **Vinculación segura** | Códigos de 8 caracteres, 30 min, un solo uso; se invalidan al generar otro o al cerrar sesión |
| **Confirmación de email** | Registro sin sesión hasta confirmar; reenvío OTP desde la app |
| **Deep link Auth** | `io.supabase.memoriaviva://login-callback/` (PKCE); el correo puede abrir la app |
| **Autorización de informes** | Edge Function: solo persona o cuidador vinculado; rate limit por usuario/hora |
| **Auditoría** | Eventos de vínculo, código e informe enviado |
| **Bloqueo de app** | PIN (4–6 dígitos) + biometría; umbral al salir / 1 min / 5 min |
| **Almacenamiento seguro** | Hash del PIN en `flutter_secure_storage`; el PIN no viaja al backend |
| **Álbum privado** | Bucket sin lectura anónima (migración aplicada en producción); URLs firmadas |
| **Edge Functions** | Cron fail-closed con secreto; CORS restringido; escape HTML en emails |
| **Higiene de dispositivo** | Backup Android restringido; minify/shrink + reglas R8 en release |
| **Firma de release** | Keystore PKCS12 fuera del repo (`tooling/create_release_keystore.ps1`) |
| **CI Play App Signing** | Workflow AAB con upload key (`.github/workflows/android-release.yml`) |
| **Portapapeles** | El código de vinculación se borra a los 60 segundos |
| **Errores de red** | Mensajes claros ante fallos DNS/conectividad en login |

Checklist: [`docs/supabase-hardening-checklist.md`](docs/supabase-hardening-checklist.md) · Deep link: [`docs/auth-deep-link.md`](docs/auth-deep-link.md).

---

## Distribución y release

| Pieza | Detalle |
| --- | --- |
| **Package ID** | `com.memoriaviva.memoria_viva` |
| **Firma** | Upload key PKCS12 + `key.properties` (sin BOM); secretos fuera de Git |
| **Artefactos** | `flutter build appbundle --release` / `flutter build apk --release` |
| **CI** | GitHub Actions genera el AAB firmado en tags `v*` o `workflow_dispatch` |
| **Play Console** | App creada; canal de **prueba interna** con AAB subido y lista de testers |
| **Documentación** | [`docs/play-app-signing.md`](docs/play-app-signing.md) |

---

## Qué demuestra el proyecto

Cada bloque responde a un problema de producto o de datos sensibles, con la regla de acceso en servidor y no solo en la UI.

### Menos decisiones, menos datos a la vista
La pantalla de inicio no muestra el mismo menú a todo el mundo. El modo **solo persona** deja lo imprescindible; el modo **visita** oculta medicación. La sesión cognitiva propone una actividad con motivo, y la dificultad adaptativa es una sugerencia que hay que aceptar. Los hallazgos de usabilidad S1/S2 se tradujeron en cambios concretos (menos iconos, CTAs mayores, modo simple).

### Cuidado compartido con límite de acceso
Persona y cuidador comparten rutina, tomas, citas, notas, encargos, ánimo, sueño, chat y álbum bajo la misma regla de vínculo. Las fotos viven en un bucket privado con límite de tamaño y tipos MIME; leer, subir o borrar exige `can_manage_patient`.

### Seguridad operativa, no solo de esquema
Además de RLS: códigos de vínculo sin UUID, informes autorizados en Edge Function, cron cerrado sin secreto, PIN solo en dispositivo, confirmación de email con deep link y auditoría. Firma de release y secretos quedan fuera de Git; el álbum privado está aplicado en producción.

### Entrega y calidad
Dominio testeado en Dart, protocolo de usabilidad documentado, CI de AAB y canal de prueba interna en Play: del diseño de producto a un binario firmado listo para testers.

---

## Arquitectura

```text
┌─────────────────────────────┐
│  Flutter (Android / iOS)    │
│  Riverpod · GoRouter · UI   │
│  Deep links · App lock      │
└──────────────┬──────────────┘
               │ Auth + PostgREST + Storage + Functions
┌──────────────▼──────────────┐
│  Supabase                    │
│  Auth (email confirm + PKCE) │
│  PostgreSQL + RLS            │
│  Storage privado (álbum)     │
│  Edge Functions (Deno)       │
│  Secrets (CRON, Resend…)     │
└──────────────────────────────┘
               │
┌──────────────▼──────────────┐
│  Play Console / CI           │
│  Upload key · AAB · Internal │
└──────────────────────────────┘
```

**Decisiones relevantes:**
- Cliente Flutter con Riverpod y GoRouter.
- Seguridad en **RLS y RPCs `SECURITY DEFINER`**, no solo en la UI.
- Roles `persona` / `cuidador` en PostgreSQL, con protección frente a escalada de rol.
- Edge Functions para correo e informes; Storage privado con URLs firmadas.
- Auth con PKCE y deep link nativo para confirmación de email.
- Reglas de dominio en Dart separadas de la UI para probar sin dispositivo.
- Modo local / invitado sin backend; widget Android limitado a toma pendiente y ayuda.
- Release con keystore externo, R8 endurecido y pipeline de AAB en GitHub Actions.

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
| Backend | Supabase Auth (PKCE), PostgreSQL, Row Level Security |
| Serverless | Supabase Edge Functions (Deno / TypeScript) |
| Email | Resend (secretos del proyecto) |
| Release | Keystore PKCS12, ProGuard/R8, GitHub Actions, Play Console |

---

## Estructura del repositorio

```text
lib/
  config/           # Entorno, deep link Auth, cliente Supabase
  core/             # Modelos, providers, servicios, router, tema
  features/         # Auth, Hoy, estimulación, asistencia, ajustes, usabilidad
  shared/           # Widgets y utilidades compartidas
supabase/
  migrations/       # Esquema, RLS, RPCs, día a día, Storage, auditoría
  functions/        # send-weekly-report, cron-weekly-reports
android/ ios/ web/  # Nativos (widget, deep links, firma release)
test/               # Dominio: sesión, dificultad, avisos, fotos, adherencia
docs/               # Capturas, usabilidad, deep link, Play Signing, checklist
.github/workflows/  # Android release AAB (upload key)
tooling/            # Keystore PKCS12 + SQL Storage privado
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

Firma y artefactos de release:

```powershell
powershell -ExecutionPolicy Bypass -File tooling/create_release_keystore.ps1
flutter build appbundle --release
flutter build apk --release
```

> No subas service role keys, `key.properties`, `.p12` ni `.jks`. La clave `anon` es pública por diseño; la protección depende de RLS, Storage y Functions.

---

## Estado del proyecto

**Portfolio en desarrollo activo.** Capacidades implementadas en código y parcialmente operadas en remoto. No es una solución clínica certificada ni una app en producción abierta en stores.

| Ámbito | Estado |
| --- | --- |
| Producto (Hoy, estimulación, cuidados, familia) | Implementado |
| Seguridad (RLS, vínculos, PIN, Edge Functions) | Implementado |
| Storage privado del álbum | **Aplicado en producción** |
| Confirmación de email + deep link (código) | Implementado |
| Usabilidad R1/R2 (código + docs) | Implementado |
| Firma release + CI AAB | Implementado |
| Play Console (app + prueba interna + AAB) | **Creado / canal activo** |
| Auth Confirm email + Redirect URL (dashboard) | Pendiente de activar en el proyecto |
| Secretos CI del keystore en GitHub | Pendiente si se usa el workflow |
| Sesiones usabilidad R2 con usuarios reales | Pendiente de ejecutar |

---

## Enlaces

- [Portfolio / caso de estudio](https://cristian-gonzalez-portfolio.vercel.app/)
- [Repositorio](https://github.com/cgonzalezcouso/memoria_viva)
- [Autor en GitHub](https://github.com/cgonzalezcouso)

---

*Memoria Viva es un proyecto tecnológico de apoyo y organización. No sustituye la valoración ni el seguimiento de profesionales sanitarios.*
