# Conectar la búsqueda (Firebase + IGDB + TMDB)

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
firebase deploy --only functions:igdb --project PROYECTO
```

(La función de películas, `tmdb`, se despliega cuando tenga sus llaves: ver la
sección 8.)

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
  huellas SHA-1 y SHA-256 de la llave de firma.
- `android/app/google-services.json` en el repo; la app lee de ahí
  `lib/data/cloud/firebase_config.dart` (no es secreto).
- La cuenta `github-deploy` tiene además **Firebase Rules Admin** para
  publicar las reglas.

Si algún día cambia la llave de firma, hay que registrar sus huellas otra vez
(con `keytool` en español usa `'-J-Duser.language=en'`, entre comillas en
PowerShell) y volver a bajar `google-services.json`.

### La llave de firma

El repo es público, así que la llave no debe vivir en él, ni siquiera cifrada:
cualquiera puede bajarla y probar contraseñas sin límite. Está en el secreto
`ANDROID_KEYSTORE_B64` (GitHub → Settings → Secrets and variables → Actions):
el archivo cifrado, en base64 (`base64 -w0 release-keystore.jks.enc`). La build
dice que lo usó («Llave de firma: del secreto»).

GitHub no deja volver a leer un secreto: hay que tener una copia guardada en
otro lado, porque sin la llave no se puede actualizar la app. El historial del
repo aún conserva la cifrada: si la contraseña no es larga y al azar, hay que
cambiar de llave.

## 8. Películas de Sunny (TMDB + IMDb)

Sunny busca películas en **TMDB** (pósters, reparto, dirección, tendencias,
recomendaciones, dónde verla) y trae la **nota de IMDb** del archivo oficial
de IMDb, que la función baja sola cada día sin llave. Igual que
con Twitch, las llaves viven en Secret Manager y la app solo conoce la URL de
la función `tmdb`.

### 8.1 Pedir las llaves (navegador, sirve el celular)

1. **TMDB** (obligatoria, gratis): crea una cuenta en
   <https://www.themoviedb.org/signup>, confirma el correo y entra a
   <https://www.themoviedb.org/settings/api>. Pide una llave de tipo
   *Developer*, uso personal, y llena el formulario (URL: el repo de GitHub).
   Copia el **API Read Access Token** (el largo, empieza con `eyJ`). También
   sirve la *API Key* corta: la función acepta las dos.
2. **OMDb** (opcional, ya casi no hace falta): la nota de IMDb sale del
   archivo oficial de IMDb. OMDb solo sirve de respaldo para las pocas
   películas que ese archivo no tenga. Si la quieres: en
   <https://www.omdbapi.com/apikey.aspx> elige *FREE*, pon tu correo y abre el
   enlace que te llega para activarla.

> TMDB, IMDb y JustWatch piden su crédito: la ficha de cada película lo
> muestra ("Information courtesy of IMDb…"). Todo es gratis para uso no
> comercial.

### 8.2 Guardarlas en Secret Manager

**Desde el navegador** (sirve el celular en modo escritorio): Google Cloud
Console → proyecto `constelar-mw` → Seguridad → **Secret Manager** →
**+ Crear secreto**:

- Nombre `TMDB_API_KEY`, valor: el token de TMDB → Crear.
- Nombre `OMDB_API_KEY`, valor: la llave de OMDb → Crear. Si no quieres
  OMDb, créalo igual con el valor `-` (la función lo toma como "sin OMDb";
  la nota de IMDb sale igual, del archivo de IMDb).

**O desde PowerShell en el PC:**

```powershell
firebase functions:secrets:set TMDB_API_KEY --project constelar-mw
```

```powershell
firebase functions:secrets:set OMDB_API_KEY --project constelar-mw
```

### 8.3 Encender el despliegue y la app

```powershell
gh variable set DEPLOY_TMDB --body true
gh variable set TMDB_PROXY_URL --body "https://us-central1-constelar-mw.cloudfunctions.net/tmdb"
```

(Sin `gh`: github.com → Constelar → **Settings → Secrets and variables →
Actions → Variables** → *New repository variable*, una por cada una.)

Después: Actions → **Functions** → *Run workflow* (despliega `tmdb`), y el
siguiente push a `main` saca la APK con las películas conectadas. Mientras
`DEPLOY_TMDB` no esté en `true`, el despliegue automático solo sube `igdb`,
para que la falta de llaves nunca rompa la búsqueda de juegos.

**Probarla:** abre en el navegador
https://us-central1-constelar-mw.cloudfunctions.net/tmdb/search?q=dune&lang=es

**Para probar en local:**

```powershell
flutter run --dart-define=IGDB_PROXY_URL=https://us-central1-constelar-mw.cloudfunctions.net/igdb --dart-define=TMDB_PROXY_URL=https://us-central1-constelar-mw.cloudfunctions.net/tmdb
```

Sin `TMDB_PROXY_URL`, la app en modo debug y la vista web usan un catálogo de
ejemplo de 8 películas (sin pósters), y el APK de release muestra la búsqueda
de películas como "todavía no conectada" (no hay forma de agregar sin ella:
solo se guardan títulos de TMDB, y juegos de IGDB).

## 9. Borrar cuenta (lo pide Google Play)

- **En la app:** Perfil → Ajustes → Cuenta → **Borrar cuenta**. Google pide elegir la
  cuenta otra vez; se borran `users/{uid}` (todas sus colecciones), sus
  Bóvedas públicas y la cuenta de Firebase Auth. Lo del teléfono se borra
  solo si se marca.
- **Por web:** la función `cuenta` publica la página
  https://us-central1-constelar-mw.cloudfunctions.net/cuenta (esa URL va en
  Play Console → Política de la app → Eliminación de datos). El correo para
  pedirlo sin la app sale de la variable del repo `SUPPORT_EMAIL`:

```powershell
gh variable set SUPPORT_EMAIL --body "tu-correo-de-soporte@ejemplo.com"
```

- **Política de privacidad:** la misma función la publica en
  https://us-central1-constelar-mw.cloudfunctions.net/cuenta/privacidad
  (`functions/src/privacy_page.ts`, español e inglés). Esa URL va en Play Console
  → Política de la app → Política de privacidad. La app la enlaza en el acceso y
  en Perfil → Ajustes → Acerca de. Si cambia lo que se guarda o quién lo recibe, hay que
  cambiarla (y su fecha), junto con el formulario de Seguridad de los datos.
- **Si alguien lo pide por correo:** comprueba que escribe desde el mismo
  correo de su cuenta; en Firebase Console → Authentication busca ese correo,
  copia su UID, borra `users/{UID}` en Firestore (Eliminar documento y
  subcolecciones), sus `bovedasPublicas/{UID}_…` y después el usuario en
  Authentication.


## 10. Resúmenes de juegos en tu idioma (Cloud Translation)

IGDB escribe los resúmenes y las historias solo en inglés. La función `igdb` los traduce al
idioma de la app (español o japonés) con Google Cloud Translation, usando su
propia cuenta de servicio: no hay llave que guardar. Cada resumen se traduce
una sola vez y queda guardado en Firestore (`translations/…`, que solo leen
las funciones).

Falta encender la API, una vez (sirve el celular):

1. Abre https://console.cloud.google.com/apis/library/translate.googleapis.com?project=constelar-mw
2. Toca **Habilitar**.

Hasta entonces, o si algo falla, el resumen y la historia salen en inglés y la app dice "Por
ahora solo está en inglés"; la función lo vuelve a intentar a los 10 minutos.
Los primeros 500.000 caracteres al mes son gratis (unos 1.000 resúmenes
nuevos); lo ya traducido no vuelve a costar.

La función cuenta las letras que pide (`translations/letters-AAAA-MM`) y se
detiene sola en 450.000 al mes: lo nuevo que pase de ahí sale en inglés hasta
el mes siguiente, y no se cobra nada. Los nombres de las guías de juegos no
gastan: su español va puesto en los datos.

Las películas y series de Sunny no lo necesitan: TMDB ya da sus resúmenes en
cada idioma.

## 11. Despertador (que las funciones no se duerman)

Las funciones se duermen tras un rato sin uso, y la primera búsqueda después
espera 2 a 4 segundos mientras despiertan. El **despertador**
(`functions/src/waker.ts`) es una función programada que cada 15 minutos pide
a `igdb` y `tmdb` las mismas tendencias con las que abre la app: así casi
nunca están dormidas, y esas listas quedan en su memoria listas para servir.

Cuesta $0: es 1 tarea de Cloud Scheduler (las 3 primeras de la cuenta son
gratis) y unos 8.600 pedidos cortos al mes, muy dentro del tramo gratis de
Cloud Run (2 millones de pedidos y 180.000 segundos de CPU). No es
`minInstances`, que cobra cada segundo aunque nadie use la app (unos US$8 a
10 al mes por función).

Ya está configurado (diciembre 2026): la API de Cloud Scheduler está
habilitada y `github-deploy@…` tiene el rol **Cloud Scheduler Admin**. Si
algún día se arma de nuevo, son esos dos pasos:

1. https://console.cloud.google.com/apis/library/cloudscheduler.googleapis.com?project=constelar-mw → **Habilitar**.
2. https://console.cloud.google.com/iam-admin/iam?project=constelar-mw → lápiz junto a `github-deploy@…` →
   **+ Agregar otro rol** → **Cloud Scheduler Admin** → **Guardar**.

Viene encendido; para apagarlo: `gh variable set DEPLOY_WAKER --body false`.
Para ver que anda: en
https://console.cloud.google.com/logs?project=constelar-mw busca
`despertador:`; cada 15 minutos sale una línea como
`igdb/trending?limit=18 200, tmdb/trending?limit=30&lang=es 200`.

## 12. La racha entre teléfonos (Firebase Cloud Messaging)

Cuando la racha se enciende en un teléfono, la app llama una vez al día a la
función `racha`, y esta manda un aviso silencioso a los otros teléfonos de la
misma cuenta para que retiren el aviso de esa noche, incluso con la app
cerrada. Cada teléfono queda en `users/{uid}/devices/{id}` con su dirección de
push; los que dejan de existir o llevan 60 días sin dar señales se ignoran.

- No necesita llaves: usa la cuenta de servicio de las funciones.
- La API **Firebase Cloud Messaging API (V1)** debe estar activa en el proyecto
  (Consola de Firebase → Configuración del proyecto → Cloud Messaging). En los
  proyectos nuevos ya viene activa.
- La app encuentra la función junto a `IGDB_PROXY_URL` (…/igdb → …/racha), o en
  `RACHA_URL` si se define.
- Costo: una ejecución al día por teléfono que enciende la racha; con miles de
  usuarios sigue dentro de lo gratis. FCM es gratis.

## 13. Informes de errores (Crashlytics)

Cuando algo falla en el teléfono de un Controlador, la APK publicada lo cuenta a
Crashlytics (`lib/data/cloud/crash_reports.dart`): los cierres, y lo que falló sin
cerrar la app (salen como *Non-fatals*: conviene quitar el filtro que muestra
solo los *Crashes*).

- **Qué no se manda:** ni la cuenta ni el correo, ni lo que alguien escribió. De
  cada error va su primera línea, sin el texto que estaba manejando. Lo que es
  solo falta de conexión no se cuenta.
- Las APK hechas en el PC en modo debug o profile no mandan nada.
- **Nombres legibles:** el código va ofuscado; `build-apk.yml` manda los símbolos
  de cada APK publicada. Si ese paso falla, la APK sale igual y queda un aviso.

**Encenderlo (una vez):** abre
https://console.firebase.google.com/project/constelar-mw/crashlytics y, si lo
ofrece, toca **Habilitar Crashlytics**. No hace falta Google Analytics. Un error
llega al volver a abrir la app después de que pasó.

En Play Console, el formulario **Seguridad de los datos** debe decir que se
recogen *registros de fallos* y *diagnósticos*, para el funcionamiento de la app.

## 14. App Check (que solo la app use las funciones)

Google certifica que el pedido viene de Constelar, en un teléfono de verdad
(Play Integrity), y las funciones `igdb` y `tmdb` lo comprueban
(`functions/src/app_check.ts`). La variable del repo `APP_CHECK` dice qué hacer:

| Valor | Qué pasa |
|---|---|
| `watch` (si no se define) | Entran todos; el registro dice quién no era la app. |
| `enforce` | Solo entra la app. |
| `off` | No se mira. |

**No lo pases a `enforce` antes de terminar estos pasos:** la búsqueda dejaría de
funcionar para todos.

### 14.1 Configurarlo (una vez)

1. Habilita la **Play Integrity API**:
   https://console.cloud.google.com/apis/library/playintegrity.googleapis.com?project=constelar-mw
2. En https://console.firebase.google.com/project/constelar-mw/appcheck/apps abre
   la app Android → **Play Integrity** y pega la huella **SHA-256** de la llave de
   firma (es la que ya está en Configuración del proyecto → Tus apps). La
   duración del token puede quedar como viene.
3. En los **ajustes avanzados** de esa misma pantalla, quita la exigencia de
   `PLAY_RECOGNIZED`. Mientras la APK se baje de GitHub, Play Store no la
   conoce, y con esa exigencia ningún teléfono pasaría. Deja la integridad del
   dispositivo en *Device integrity*.

### 14.2 Comprobar y encender

1. Con la APK nueva en tus teléfonos, busca un juego y mira
   https://console.cloud.google.com/logs?project=constelar-mw con `app-check`:
   - `app-check igdb ok`: la app, certificada.
   - `missing`: sin certificar (una versión anterior, un teléfono sin Google
     Play, o alguien de fuera).
   - `bad`: un certificado falso o vencido.
2. Cuando lo de tus teléfonos salga siempre en `ok`:

```powershell
gh variable set APP_CHECK --body enforce
gh workflow run functions.yml
```

3. Para volver atrás, lo mismo con `watch`.

Con `enforce`, las versiones anteriores de la app se quedan sin búsqueda hasta
que se actualicen, y también los teléfonos sin Google Play. La dirección de la
función deja de abrirse en el navegador (responde `401`), salvo lo que pide el
despertador: `/igdb/trending?limit=18`.

### 14.3 Más adelante

- **Al publicar en Play Store:** Google firma la app con otra llave. Agrega en App
  Check (y en Tus apps) la SHA-256 que muestra Play Console → Integridad de la
  app, y vincula ahí el proyecto `constelar-mw`. Si todos la bajan de Play, vuelve
  a exigir `PLAY_RECOGNIZED`.
- **Firestore:** la app ya manda su certificado. Se puede exigir en App Check →
  APIs → Cloud Firestore → **Aplicar**, cuando las métricas de esa pantalla
  muestren casi todo verificado. Deja sin sincronizar a las versiones anteriores.
- **Probar desde el PC con `enforce`:** una APK de debug escribe en `adb logcat` un
  *debug token*; agrégalo en App Check → Apps → menú de la app → *Administrar
  tokens de depuración*.
- Google permite unas 10.000 certificaciones al día, y cada teléfono en uso pide
  una más o menos cada hora.

## 15. Traer los juegos de Steam

La tarjeta «Desde Steam» (Ajustes y primeros pasos) solo aparece cuando la
función `igdb` tiene la llave de Steam. Sin ella todo lo demás sigue igual.

1. Entra a https://steamcommunity.com/dev/apikey con tu cuenta de Steam (pide
   que la cuenta haya comprado algo) y crea la llave. En «dominio» sirve
   `constelar-mw.web.app`. No la pegues en un chat ni en el código.
2. Guárdala en Secret Manager como `STEAM_API_KEY` (Consola → proyecto
   `constelar-mw` → Seguridad → Secret Manager → + Crear secreto), o:

   ```powershell
   firebase functions:secrets:set STEAM_API_KEY --project constelar-mw
   ```

3. Recién entonces, enciende el despliegue y vuelve a correr **Functions**:

   ```powershell
   gh variable set DEPLOY_STEAM --body true
   ```

   En ese orden: con la variable encendida y sin el secreto, el despliegue
   de las funciones falla.

**Probarla:** https://us-central1-constelar-mw.cloudfunctions.net/igdb/steam
debe decir `{"ready":true}`.

Steam permite 100.000 consultas al día por llave; cada persona que trae su
biblioteca gasta una o dos. El perfil no se guarda en el servidor
(`functions/src/steam.ts`).

## 16. Las guías de los juegos (caminos y logros)

Los caminos ya hechos y los trofeos de cada juego están en
`functions/guias.enc`, cifrados: el repositorio es público y esos textos no
deben quedar a la vista. Al publicar, el workflow «Functions» los abre con el
secreto `GUIAS_KEY` y los deja junto a la función `igdb`.

1. En GitHub: Settings → Secrets and variables → Actions → New repository
   secret. Nombre `GUIAS_KEY`, valor la llave.
2. El próximo push a `main` que toque `functions/` las publica. En el paso
   «Guides» sale cuántas son.

Sin el secreto todo lo demás funciona: la app no ofrece caminos hechos ni
trofeos de PlayStation. Los logros de Steam no lo necesitan: se piden a Steam
en el momento, sin llave.

Para cambiarlas (con los `<id de IGDB>.json` en una carpeta):

```bash
tar cJ -C carpeta . | openssl enc -aes-256-cbc -pbkdf2 -iter 200000 \
  -pass env:GUIAS_KEY -out functions/guias.enc
```
