import { contactEmail, PAGE_STYLE } from './page.js';

/**
 * The public page Google Play asks for: how to delete a Constelar account
 * and its data, from the app or by asking without it. Spanish and English.
 */
export function deletionPage(contact: string): string {
  const email = contactEmail(contact);
  const subject = encodeURIComponent('Borrar mi cuenta de Constelar / Delete my Constelar account');
  const ask = email
    ? `<a class="btn" href="mailto:${email}?subject=${subject}">${email}</a>`
    : '<em>(contacto por definir)</em>';
  return `<!DOCTYPE html>
<html lang="es">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Constelar · Borrar tu cuenta</title>
<style>
${PAGE_STYLE}</style>
</head>
<body>
<main>
  <h1>Borrar tu cuenta de Constelar</h1>
  <p class="sub">Constelar · Tsuki y Sunny</p>

  <h2>Desde la app</h2>
  <div class="card">
    <ol>
      <li>Abre Constelar y entra a <strong>Perfil</strong> y luego a <strong>Ajustes</strong> (el engranaje de arriba).</li>
      <li>En <strong>Cuenta</strong>, toca <strong>Borrar cuenta</strong>.</li>
      <li>Elige si también quieres borrar lo guardado en el teléfono y toca <strong>Borrar para siempre</strong>.</li>
      <li>Google te pedirá elegir tu cuenta otra vez para confirmar. Listo: se borra al momento.</li>
    </ol>
  </div>

  <h2>Sin la app</h2>
  <div class="card">
    <p>Escribe desde el <strong>mismo correo de Google</strong> con el que entraste a Constelar, pidiendo borrar tu cuenta:</p>
    <p>${ask}</p>
    <p class="muted">Borramos la cuenta y todos sus datos en un plazo de 30 días y te avisamos al terminar.</p>
  </div>

  <h2>Qué se borra</h2>
  <div class="card">
    <ul>
      <li>Tu cuenta (inicio de sesión con Google).</li>
      <li>Tu copia en la nube: juegos, películas y series, horas, notas, reseñas, Seron, Solen, Usurpadores, Bóvedas, Travesías y preferencias.</li>
      <li>Tus Bóvedas públicas.</li>
    </ul>
    <p class="muted">Más detalles en la <a href="/cuenta/privacidad">política de privacidad</a>. No se guarda ninguna copia después de borrar. Lo que está solo en tu teléfono se borra si lo eliges en la app, o al desinstalarla.</p>
  </div>

  <hr>

  <h1>Delete your Constelar account</h1>
  <h2>From the app</h2>
  <div class="card">
    <ol>
      <li>Open Constelar and go to <strong>Profile</strong> and then <strong>Settings</strong> (the gear at the top).</li>
      <li>Under <strong>Account</strong>, tap <strong>Delete account</strong>.</li>
      <li>Choose whether to also delete what's saved on the phone, and tap <strong>Delete forever</strong>.</li>
      <li>Google will ask you to pick your account again to confirm. It's deleted right away.</li>
    </ol>
  </div>
  <h2>Without the app</h2>
  <div class="card">
    <p>Write from the <strong>same Google email</strong> you signed in with, asking to delete your account:</p>
    <p>${ask}</p>
    <p class="muted">We delete the account and all its data within 30 days and let you know when it's done.</p>
  </div>
  <h2>What is deleted</h2>
  <div class="card">
    <ul>
      <li>Your account (Google sign-in).</li>
      <li>Your cloud copy: games, movies and series, hours, ratings, reviews, Seron, Solen, Usurpadores, Bóvedas, Journeys and preferences.</li>
      <li>Your public Bóvedas.</li>
    </ul>
    <p class="muted">More in the <a href="/cuenta/privacidad#en">privacy policy</a>. No copy is kept after deletion. Data stored only on your phone is deleted if you choose so in the app, or when you uninstall it.</p>
  </div>
</main>
</body>
</html>`;
}
