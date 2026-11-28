# Play App Signing + CI (Memoria Viva)

Google Play App Signing usa **dos claves**:

1. **App signing key** — la guarda Google; firma lo que llega a los usuarios.
2. **Upload key** — la tuya; firma el AAB que subes (o que genera CI).

## Una sola vez en Play Console

1. Crea la app en [Play Console](https://play.google.com/console).
2. En **Configuración → Integridad de la app → Firma de aplicaciones**, acepta Play App Signing.
3. Genera la upload key localmente (si aún no existe):

```powershell
powershell -ExecutionPolicy Bypass -File tooling/create_release_keystore.ps1
```

Genera `android/keystore/memoria_viva-release.p12` (PKCS12) y `android/key.properties` **sin BOM**.

4. En la primera subida, Play te pedirá el certificado de la upload key (o exporta el `.pem` con `keytool -export`).
5. Guarda el `.p12` y las contraseñas en un gestor de secretos; **nunca en Git**.

## Secretos de GitHub Actions

En el repo → **Settings → Secrets and variables → Actions**:

| Secreto | Valor |
| --- | --- |
| `ANDROID_KEYSTORE_BASE64` | Contenido del `.jks` en base64 |
| `ANDROID_KEYSTORE_PASSWORD` | Password del almacén |
| `ANDROID_KEY_PASSWORD` | Password de la clave |
| `ANDROID_KEY_ALIAS` | `memoria_viva` |

En Windows, para generar el base64:

```powershell
[Convert]::ToBase64String([IO.File]::ReadAllBytes('android\keystore\memoria_viva-release.p12')) | Set-Clipboard
```

## Workflow

`.github/workflows/android-release.yml`:

- se dispara con `workflow_dispatch` o tags `v*`,
- construye `app-release.aab` firmado con la upload key,
- publica el artefacto (14 días),
- borra el keystore del runner al terminar.

Sube el AAB a Play Console (producción / prueba interna). Play lo re-firma con la App Signing key.

## Comprobar la firma localmente

```bash
flutter build appbundle --release
jarsigner -verify -verbose -certs build/app/outputs/bundle/release/app-release.aab
```
