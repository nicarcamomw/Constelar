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

## 5. (Opcional) Despliegues automáticos

Para que cada cambio en `functions/` se despliegue solo desde GitHub:

1. En Google Cloud → IAM → **Cuentas de servicio**, crea una con los roles
   Cloud Functions Admin, Service Account User, Cloud Build Editor,
   Artifact Registry Administrator, Secret Manager Viewer y Cloud Run Admin.
   Descarga su clave JSON.
2. Guárdala como secreto del repo y activa el despliegue:

```powershell
Get-Content ruta\a\la-clave.json -Raw | gh secret set FIREBASE_SERVICE_ACCOUNT
```

```powershell
gh variable set FIREBASE_PROJECT --body "PROYECTO"
```

```powershell
gh variable set DEPLOY_FUNCTIONS --body "true"
```

Después borra el JSON de tu PC.
