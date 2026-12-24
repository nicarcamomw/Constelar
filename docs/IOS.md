# Constelar en iPhone

`.github/workflows/build-ios.yml` arma la app de iPhone en un Mac de GitHub
con cada cambio en `main`. Hay dos formas de instalarla. Necesita iOS 15 o
posterior.

| | Gratis (Sideloadly) | TestFlight |
|---|---|---|
| Costo | Nada | Apple Developer, US$99 al año |
| Computador | Sí, con cable | No |
| Dura | 7 días, y se vuelve a instalar | 90 días por build; se actualiza sola |

## 1. Gratis, con un computador

Lo hace quien tiene el iPhone, con su propio Apple ID:

1. En el computador (Windows o Mac), descarga la app:
   <https://github.com/nicarcamomw/Constelar/releases/download/ios-latest/constelar.ipa>
2. Instala [Sideloadly](https://sideloadly.io). En Windows pide además iTunes
   e iCloud, en las versiones de la página de Apple (no las de Microsoft Store).
3. Conecta el iPhone con el cable y toca **Confiar**.
4. Arrastra `constelar.ipa` a Sideloadly, escribe tu Apple ID y toca **Start**.
5. En el iPhone: Ajustes → General → **VPN y gestión de dispositivos** → tu
   Apple ID → **Confiar**.
6. Ajustes → Privacidad y seguridad → **Modo de desarrollador** → activar. El
   iPhone se reinicia.

A los 7 días deja de abrirse: repite el paso 4 **sin borrar la app**, y tu
biblioteca sigue ahí.

> Sideloadly no es de Apple y pide la contraseña del Apple ID. Si prefieres no
> usar el tuyo de siempre, crea otro solo para esto.

## 2. TestFlight (configurar una vez)

1. Inscríbete en <https://developer.apple.com/programs/enroll/>.
2. Registra el identificador en
   <https://developer.apple.com/account/resources/identifiers/list> → **+** →
   App IDs → App → *Explicit* → `com.metaworks.constelar`.
3. Crea la app en <https://appstoreconnect.apple.com/apps> → **+** → *Nueva
   app* → iOS, con ese identificador.
4. Crea la llave en App Store Connect → Usuarios y acceso → **Integraciones** →
   *Claves de equipo* → **+**, con acceso **Administrador** (hace falta para que
   Apple firme la app en su lado). Descarga el `.p8`: solo se puede una vez.
5. Guárdalo en GitHub → Settings → Secrets and variables → Actions:

   | Tipo | Nombre | Valor |
   |---|---|---|
   | Variable | `APPLE_TEAM_ID` | El *Team ID* (developer.apple.com → Membership) |
   | Secreto | `APP_STORE_KEY_ID` | El *Key ID* de la llave |
   | Secreto | `APP_STORE_ISSUER_ID` | El *Issuer ID*, arriba de la lista de llaves |
   | Secreto | `APP_STORE_KEY` | Todo el texto del archivo `.p8` |

6. Actions → **iOS** → *Run workflow*. La build aparece en TestFlight a los
   pocos minutos.
7. Invita a tu socio en Usuarios y acceso, y agrégalo a un grupo de **pruebas
   internas** en la pestaña TestFlight (así no pasa por la revisión de Apple).
   Instala la app **TestFlight** en su iPhone y acepta la invitación.

## Qué no tiene todavía en iPhone

- **Cuenta y nube:** falta registrar la app de iOS en Firebase. La biblioteca
  queda solo en el teléfono; se puede llevar con el respaldo de Perfil.
- **Avisos**, el widget y los accesos directos del ícono: solo están hechos
  para Android.
- **App Check:** con `APP_CHECK` en `enforce` (docs/FIREBASE.md, sección 14),
  la búsqueda dejaría de funcionar en iPhone. En `watch` funciona.
