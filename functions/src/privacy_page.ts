import { contactEmail, PAGE_STYLE } from './page.js';

/** The day the policy last changed: with every change to what it says. */
const UPDATED = { es: '30 de diciembre de 2026', en: 'December 30, 2026' };

/**
 * The privacy policy: public, for Google Play and for whoever uses the app
 * (Acerca de, the login). Spanish and English. It says what the code does:
 * a change in what is kept, or in who gets it, changes this page too.
 */
export function privacyPage(contact: string): string {
  const email = contactEmail(contact);
  const mail = (missing: string) => (email ? `<a href="mailto:${email}">${email}</a>` : `<em>(${missing})</em>`);
  return `<!DOCTYPE html>
<html lang="es">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Constelar · Política de privacidad</title>
<style>
${PAGE_STYLE}
  a { color: #ffb547; }
</style>
</head>
<body>
<main>
  <p class="muted"><a href="#en">Read in English</a></p>
  <h1>Política de privacidad</h1>
  <p class="sub">Constelar · Actualizada el ${UPDATED.es}</p>

  <div class="card">
    <ul>
      <li>Puedes usar Constelar <strong>sin cuenta</strong>: tu biblioteca queda en tu teléfono.</li>
      <li>No hay publicidad, no vendemos tus datos y no seguimos lo que haces en la app para estudiarte.</li>
      <li>Si entras con Google, guardamos una copia de tu biblioteca para que la tengas en otros teléfonos. Puedes borrarla cuando quieras.</li>
    </ul>
  </div>

  <h2>Quién responde</h2>
  <p>Constelar (com.metaworks.constelar) es una app de Metaworks Company. Para cualquier duda o pedido sobre tus datos: ${mail('contacto por definir')}.</p>

  <h2>Qué se guarda en tu teléfono</h2>
  <p>Tus juegos, películas y series, horas, notas, reseñas, Bóvedas, progreso y preferencias. Si tienes activada la copia de seguridad de Android, Google puede incluirlos en la copia de tu propia cuenta. El respaldo que creas desde Ajustes es un archivo tuyo: queda donde tú lo guardes.</p>

  <h2>Qué se guarda si entras con Google</h2>
  <div class="card">
    <ul>
      <li><strong>Tu cuenta:</strong> nombre, correo, foto e identificador que entrega Google. Nunca vemos tu contraseña.</li>
      <li><strong>La copia de tu biblioteca:</strong> todo lo de la lista anterior.</li>
      <li><strong>Tus teléfonos:</strong> una dirección de avisos por cada uno, para que la racha encendida en uno apague el aviso en los demás.</li>
    </ul>
    <p class="muted">Solo tu cuenta puede leer esa copia desde la app.</p>
  </div>

  <h2>Lo que haces público</h2>
  <p>Nada, por ahora. Tus Bóvedas son privadas: solo tú las ves. Las que alguien hizo públicas con una versión anterior de la app ya no se muestran a nadie más, y su copia pública se borra cuando esa persona abre la versión nueva con su cuenta.</p>

  <h2>Qué se envía al usar la app, con o sin cuenta</h2>
  <div class="card">
    <ul>
      <li><strong>Búsquedas y fichas:</strong> lo que buscas o abres pasa por nuestro servidor en Google Cloud, junto con el idioma y el país configurados en tu teléfono (no tu ubicación), y de ahí se consulta a IGDB, TMDB u OMDb. A ellos no les llega quién eres ni tu dirección IP. Google guarda un registro técnico de esos pedidos, con la dirección IP, durante unos 30 días.</li>
      <li><strong>Si traes tus juegos de Steam:</strong> el perfil que escribes pasa por nuestro servidor y se lo preguntamos a Steam, que responde con tus juegos y sus horas. No lo guardamos ahí: queda solo en tu teléfono, para que puedas actualizarlos después.</li>
      <li><strong>Imágenes y tráilers:</strong> las portadas y pósters se bajan directo de IGDB, TMDB y YouTube, y los tráilers se ven en el reproductor de YouTube. Esos servicios reciben tu dirección IP, y YouTube puede usar cookies según su propia política.</li>
      <li><strong>Informes de errores:</strong> cuando algo falla, Firebase Crashlytics recibe el error, el modelo del teléfono, la versión de Android y de la app, y un identificador de la instalación. No incluye tu cuenta ni lo que escribiste. Se conservan unos 90 días.</li>
      <li><strong>Protección contra abusos:</strong> Google comprueba que los pedidos vengan de la app en un teléfono real (App Check y Play Integrity).</li>
    </ul>
  </div>

  <h2>Con quién se comparte</h2>
  <p>Con <a href="https://policies.google.com/privacy?hl=es">Google</a> (Firebase y Google Cloud), que guarda y procesa los datos por nosotros. La copia de tu biblioteca se guarda en Santiago de Chile; las búsquedas se procesan en Estados Unidos, y otros servicios de Google pueden hacerlo en más países. También reciben lo descrito arriba <a href="https://www.igdb.com">IGDB</a>, <a href="https://www.themoviedb.org/privacy-policy">TMDB</a> y YouTube. Con nadie más, salvo que una ley nos obligue.</p>

  <h2>Cuánto tiempo</h2>
  <p>Tu cuenta y su copia, hasta que las borres. Lo de tu teléfono, hasta que lo borres o desinstales la app. Cerrar sesión no borra la copia de la nube.</p>

  <h2>Tus derechos</h2>
  <ul>
    <li><strong>Ver y corregir</strong> tus datos: en la app.</li>
    <li><strong>Llevártelos:</strong> Perfil → Ajustes → Traer y respaldar.</li>
    <li><strong>Borrarlos:</strong> Perfil → Ajustes → Cuenta → Borrar cuenta, o <a href="/cuenta">por esta página</a>.</li>
    <li><strong>Oponerte o preguntar</strong> por cualquier otro uso: escríbenos. Respondemos en un plazo de 30 días. También puedes reclamar ante la autoridad de protección de datos de tu país.</li>
  </ul>
  <p>Usamos tus datos para darte lo que pides (guardar y sincronizar tu biblioteca, buscar), y los informes de errores y registros técnicos para que la app funcione y sea segura.</p>

  <h2>Seguridad</h2>
  <p>Todo viaja cifrado y la nube solo deja entrar a cada cuenta a lo suyo. Ningún sistema es infalible: si algo afectara tus datos, te avisaríamos.</p>

  <h2>Menores</h2>
  <p>Constelar no está dirigida a menores de 13 años, y no recogemos sus datos a sabiendas. Si crees que un menor creó una cuenta, escríbenos y la borramos.</p>

  <h2>Cambios</h2>
  <p>Si esta política cambia, lo verás aquí con su nueva fecha.</p>

  <hr>

  <section id="en" lang="en">
  <h1>Privacy policy</h1>
  <p class="sub">Constelar · Updated ${UPDATED.en}</p>

  <div class="card">
    <ul>
      <li>You can use Constelar <strong>without an account</strong>: your library stays on your phone.</li>
      <li>There are no ads, we don't sell your data, and we don't track what you do in the app to profile you.</li>
      <li>If you sign in with Google, we keep a copy of your library so you have it on your other phones. You can delete it whenever you want.</li>
    </ul>
  </div>

  <h2>Who is responsible</h2>
  <p>Constelar (com.metaworks.constelar) is an app by Metaworks Company. For any question or request about your data: ${mail('contact to be defined')}.</p>

  <h2>What is kept on your phone</h2>
  <p>Your games, movies and series, hours, ratings, reviews, Bóvedas, progress and preferences. If Android's backup is on, Google may include them in the backup of your own account. The backup you make from Settings is your own file: it stays where you save it.</p>

  <h2>What is kept if you sign in with Google</h2>
  <div class="card">
    <ul>
      <li><strong>Your account:</strong> the name, email, photo and identifier Google gives us. We never see your password.</li>
      <li><strong>The copy of your library:</strong> everything in the list above.</li>
      <li><strong>Your phones:</strong> a notification address for each, so a streak lit on one takes back the reminder on the others.</li>
    </ul>
    <p class="muted">Only your account can read that copy from the app.</p>
  </div>

  <h2>What you make public</h2>
  <p>Nothing, for now. Your Bóvedas are private: only you see them. Those someone made public with an earlier version of the app are no longer shown to anyone else, and their public copy is deleted once that person opens the new version with their account.</p>

  <h2>What is sent as you use the app, with or without an account</h2>
  <div class="card">
    <ul>
      <li><strong>Searches and details:</strong> what you search for or open goes through our server on Google Cloud, with the language and country set on your phone (not your location), and from there IGDB, TMDB or OMDb are asked. They don't receive who you are or your IP address. Google keeps a technical log of those requests, with the IP address, for about 30 days.</li>
      <li><strong>If you bring your games from Steam:</strong> the profile you type goes through our server and we ask Steam about it, which answers with your games and their hours. We don't keep it there: it stays only on your phone, so you can update them later.</li>
      <li><strong>Pictures and trailers:</strong> covers and posters are downloaded straight from IGDB, TMDB and YouTube, and trailers play in YouTube's player. Those services receive your IP address, and YouTube may use cookies under its own policy.</li>
      <li><strong>Error reports:</strong> when something fails, Firebase Crashlytics receives the error, the phone's model, the Android and app versions, and an identifier of the installation. It doesn't include your account or what you wrote. They are kept for about 90 days.</li>
      <li><strong>Protection from abuse:</strong> Google checks that requests come from the app on a real phone (App Check and Play Integrity).</li>
    </ul>
  </div>

  <h2>Who it is shared with</h2>
  <p>With <a href="https://policies.google.com/privacy?hl=en">Google</a> (Firebase and Google Cloud), which stores and processes the data for us. The copy of your library is stored in Santiago, Chile; searches are processed in the United States, and other Google services may do so in more countries. <a href="https://www.igdb.com">IGDB</a>, <a href="https://www.themoviedb.org/privacy-policy">TMDB</a> and YouTube also receive what is described above. No one else, unless a law requires it.</p>

  <h2>For how long</h2>
  <p>Your account and its copy, until you delete them. What's on your phone, until you delete it or uninstall the app. Signing out doesn't delete the cloud copy.</p>

  <h2>Your rights</h2>
  <ul>
    <li><strong>See and correct</strong> your data: in the app.</li>
    <li><strong>Take it with you:</strong> Profile → Settings → Import and back up.</li>
    <li><strong>Delete it:</strong> Profile → Settings → Account → Delete account, or <a href="/cuenta">through this page</a>.</li>
    <li><strong>Object or ask</strong> about any other use: write to us. We answer within 30 days. You can also complain to your country's data protection authority.</li>
  </ul>
  <p>We use your data to give you what you ask for (keeping and syncing your library, searching), and error reports and technical logs to keep the app working and safe.</p>

  <h2>Security</h2>
  <p>Everything travels encrypted, and the cloud lets each account into its own data only. No system is infallible: if something affected your data, we would tell you.</p>

  <h2>Children</h2>
  <p>Constelar is not directed to children under 13, and we don't knowingly collect their data. If you think a child made an account, write to us and we'll delete it.</p>

  <h2>Changes</h2>
  <p>If this policy changes, you'll see it here with its new date.</p>
  </section>
</main>
</body>
</html>`;
}
