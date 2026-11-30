# Conectar la búsqueda (Firebase + IGDB)

La búsqueda pasa por una Cloud Function (`functions/`) que guarda las
credenciales de Twitch en Secret Manager. La app solo conoce la URL de esa
función. Estos pasos se hacen **una vez**.

## 1. Proyecto de Firebase

1. Crea un proyecto en <https://console.firebase.google.com> llamado **Constelar**.
   No hace falta Google Analytics.
2. Pásalo al plan **Blaze** (*Uso y facturación → Modificar plan*). Hace falta
   porque la función llama a IGDB, que está fuera de Google. Con el uso de
   Constelar queda dentro de la capa gratis (2 millones de llamadas al mes).
3. Recomendado: crea un **presupuesto con alerta** de US$1 en Google Cloud
   Billing, para enterarte si algo se dispara.

## 2. App de Twitch (credenciales de IGDB)

1. Activa la verificación en dos pasos en tu cuenta de Twitch (es obligatoria).
2. Entra a <https://dev.twitch.tv/console/apps> → **Register Your Application**:
   - Name: `Constelar`
   - OAuth Redirect URLs: `http://localhost`
   - Category: `Application Integration`
   - Client Type: `Confidential`
3. Abre la app creada, copia el **Client ID** y genera un **Client Secret**
   con *New Secret*.

> IGDB es gratis para uso no comercial. Si algún día Constelar se monetiza,
> hay que revisar sus condiciones comerciales.

## 3. Guardar las credenciales y desplegar

Desde la carpeta del proyecto (cambia `PROYECTO` por el ID que te dio Firebase):

```powershell
firebase functions:secrets:set TWITCH_CLIENT_ID --project PROYECTO
```

```powershell
firebase functions:secrets:set TWITCH_CLIENT_SECRET --project PROYECTO
```

Cada comando te pide el valor: pégalo ahí (no queda en el historial ni en el repo).

```powershell
firebase deploy --only functions --project PROYECTO
```

El primer despliegue ofrece activar las APIs que faltan: dile que sí. Al final
imprime la URL de la función, algo como
`https://us-central1-PROYECTO.cloudfunctions.net/igdb`. Pruébala:

```powershell
curl "https://us-central1-PROYECTO.cloudfunctions.net/igdb/search?q=hollow"
```

## 4. Decirle a la app dónde está

```powershell
gh variable set IGDB_PROXY_URL --body "https://us-central1-PROYECTO.cloudfunctions.net/igdb"
```

Desde el siguiente push a `main`, el APK sale con la búsqueda conectada. Para
probar en local:

```powershell
flutter run --dart-define=IGDB_PROXY_URL=https://us-central1-PROYECTO.cloudfunctions.net/igdb
```

Sin esa URL, la app en modo debug y la vista web usan un catálogo de ejemplo,
y el APK de release muestra la búsqueda como "todavía no conectada".

## 5. Despliegues automáticos (configurar una vez en el PC)

Después de esto, cada cambio que llegue a `main` despliega las funciones
solo, igual que la APK. Desde el celular basta con subir a main (o pedírselo
a Claude con "sube").

### 5.1 Cuenta de servicio (navegador del PC)

1. Abre https://console.cloud.google.com/iam-admin/serviceaccounts?project=constelar-mw
2. **+ Crear cuenta de servicio** → nombre `github-deploy` → **Crear y continuar**.
3. Dale estos roles (botón **+ Agregar otro rol** para cada uno):
   - Cloud Functions Admin
   - Service Account User
   - Cloud Build Editor
   - Artifact Registry Administrator
   - Cloud Run Admin
   - Secret Manager Admin (al desplegar, Firebase revisa quién puede leer el secreto)
   - Firebase Viewer
   - Service Usage Consumer
4. **Listo**. Entra a la cuenta `github-deploy` → pestaña **Claves** →
   **Agregar clave → Crear clave nueva → JSON**. Se descarga un archivo `.json`.
   Es una contraseña de tu proyecto: no lo compartas ni lo subas al repo.

> Si al crear la clave sale un error de política ("key creation is
> disabled"), el proyecto no permite claves: avisa a Claude y se configura
> sin clave (Workload Identity).

5. Enciende la API de facturación (Firebase la consulta al desplegar y la
   cuenta de servicio no puede encenderla):

```bash
gcloud services enable cloudbilling.googleapis.com --project constelar-mw
```

### 5.2 Guardarla en GitHub (PowerShell en el PC)

En la carpeta del repo, con `gh` ya iniciado (`gh auth status`):

```powershell
Get-Content $HOME\Downloads\constelar-mw-*.json -Raw | gh secret set FIREBASE_SERVICE_ACCOUNT
gh variable set FIREBASE_PROJECT --body "constelar-mw"
gh variable set DEPLOY_FUNCTIONS --body "true"
```

(Sin `gh`: en github.com → Constelar → **Settings → Secrets and variables →
Actions**, crea el secreto `FIREBASE_SERVICE_ACCOUNT` pegando todo el JSON, y
en **Variables** las dos de arriba.)

Después borra el JSON:

```powershell
Remove-Item $HOME\Downloads\constelar-mw-*.json
```

### 5.3 Probarlo

```powershell
gh workflow run functions.yml
gh run watch
```

O todos de una vez desde Cloud Shell:

```bash
SA=github-deploy@constelar-mw.iam.gserviceaccount.com
for r in cloudfunctions.admin iam.serviceAccountUser cloudbuild.builds.editor artifactregistry.admin run.admin secretmanager.admin firebase.viewer serviceusage.serviceUsageConsumer; do
  gcloud projects add-iam-policy-binding constelar-mw --member=serviceAccount:$SA --role=roles/$r --condition=None -q >/dev/null && echo "ok $r"
done
```

Tiene que terminar en verde y el paso **Deploy** debe decir que desplegó
(no "tested but not deployed"). Si falla por un permiso, el log dice cuál
falta: agrégaselo a `github-deploy` en el paso 5.1.3.

## 6. Desde el celular, ya configurado

- **Subir cambios**: pídeselo a Claude ("sube"). Se arma la APK y, si
  cambió `functions/`, se despliegan solas.
- **Bajar la APK**: siempre en
  https://github.com/nicarcamomw/Constelar/releases/download/apk-latest/constelar.apk
- **Volver a desplegar a mano**: github.com (modo escritorio) → Actions →
  Functions → **Run workflow**.
- **Ver si algo falló**: app de GitHub → Constelar → Actions.
- **Cambiar el secreto de Twitch** (si lo rotas): Google Cloud Console →
  Seguridad → **Secret Manager** → `TWITCH_CLIENT_SECRET` → **+ Nueva
  versión** → pega el nuevo → Agregar. Después, Actions → Functions → Run
  workflow, para que la función tome la versión nueva.
- **Probar el servidor**: abre en el navegador
  https://us-central1-constelar-mw.cloudfunctions.net/igdb/search?q=zelda

## 7. Cuenta y nube (ya configurado)

- **Authentication → Google** activado.
- **Firestore** `(default)` en `southamerica-west1`, reglas en `firestore.rules`.
- **App Android** `1:447280779291:android:0edaa191701cf7942ba8be` con las
  huellas SHA-1 y SHA-256 de la llave de firma (`android/app/release-keystore.jks.enc`).
- `android/app/google-services.json` en el repo; la app lee de ahí
  `lib/data/cloud/firebase_config.dart` (no es secreto).
- La cuenta `github-deploy` tiene además **Firebase Rules Admin** para
  publicar las reglas.

Si algún día cambia la llave de firma, hay que registrar sus huellas otra vez
(con `keytool` en español usa `'-J-Duser.language=en'`, entre comillas en
PowerShell) y volver a bajar `google-services.json`.
