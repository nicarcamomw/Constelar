# Ficha de Constelar en Google Play

Textos listos para copiar en Play Console, más lo que hay que responder en sus
formularios. Todo lo que dicen está hecho en la app. Si algo cambia, se cambia
aquí primero.

- **Nombre del paquete:** `com.metaworks.constelar`
- **Tipo:** aplicación (no juego) · **Categoría:** Entretenimiento
- **Precio:** sin costo, sin anuncios, sin compras
- **Política de privacidad:** `https://us-central1-constelar-mw.cloudfunctions.net/cuenta/privacidad`
- **Borrar la cuenta:** `https://us-central1-constelar-mw.cloudfunctions.net/cuenta`

---

## 1. Antes de publicar

1. **Un correo de soporte.** Lo piden la ficha y las páginas de privacidad y de
   borrar la cuenta, donde sale de la variable `SUPPORT_EMAIL`
   (`docs/FIREBASE.md`, sección 9). Mejor uno solo para la app: es público.
2. **La cuenta de desarrollador** (25 dólares, una vez) y la prueba cerrada: 12
   personas durante 14 días seguidos si la cuenta es personal y nueva.

### Las Bóvedas públicas, escondidas

Muestran un nombre y títulos escritos por otras personas. Para Google eso es
contenido de usuarios, y pide poder reportarlo, bloquear a quien lo escribió y
aceptar unas reglas antes de publicar. Hasta tener eso, nadie las ve: la app no
las muestra ni las sube, y las reglas de Firestore solo dejan leer las propias.

Para abrirlas de nuevo: hacer lo de arriba, preguntar otra vez a quien ya tenía
alguna pública, abrir la lectura en `firestore.rules`, encender
`BOVEDAS_PUBLICAS` en el build y actualizar la política de privacidad y los
formularios de abajo.

---

## 2. Textos

Topes de Google: nombre 30, descripción breve 80, descripción completa 4000.

### Español

**Nombre**

```text es-nombre
Constelar: juegos y películas
```

**Descripción breve**

```text es-breve
Tus juegos, películas y series en un cielo que crece con lo que juegas y ves.
```

**Descripción completa**

```text es-completa
Todo lo que juegas y ves, en un mismo cielo.

Constelar lleva la cuenta de tus videojuegos, películas y series, y la convierte en luz. Cada juego que terminas enciende una estrella. Cada título que ves deja una brasa alrededor del sol.

DOS MUNDOS EN UNA APP

Tsuki, la luna, guarda tus videojuegos: pendientes, en curso, terminados y abandonados, con tus horas, tu nota y tus reseñas.

Sunny, el sol, guarda tus películas y series: por ver, viendo y vistas, episodio por episodio.

Cambias de uno a otro con un toque, y todo cambia con él: el cielo, los colores y lo que muestra cada pantalla.

ENCUENTRA QUÉ JUGAR Y QUÉ VER

• Busca entre miles de juegos, películas, series y personas.
• Filtra por género, época, consola o plataforma de streaming.
• Mira en qué plataformas de tu país está cada película o serie.
• Explora novedades, próximos estrenos y títulos parecidos a los que te gustaron.
• ¿No sabes qué elegir? Pide una sorpresa, o algo que se termine en una noche.

NO TE PIERDAS NADA

• Avisos el día que sale un juego que esperas o el próximo episodio de tus series.
• Un calendario con todo lo que viene.
• Un widget con la luna de hoy, tu racha y lo que estás viendo.

AVANZA MIENTRAS JUEGAS Y VES

• Gana Seron con tus juegos y Solen con tus películas y series, y sube de nivel en cada mundo.
• Cumple Travesías: metas nuevas cada semana y cada mes, a tu medida.
• Consigue a los Usurpadores, 40 personajes con su propia historia. Se ganan jugando y viendo de verdad: nada se compra.
• Lee la Crónica de Constelar, que se abre a medida que avanzas.

TUYO DE VERDAD

• Tu biblioteca queda en tu teléfono: ábrela sin cuenta y sin conexión.
• Si entras con Google, la tienes también en tus otros teléfonos.
• Trae lo que ya tenías en Steam, Letterboxd o IMDb.
• Guarda un respaldo cuando quieras, y borra tu cuenta desde la app.
• Sin anuncios.

ADEMÁS

• Bóvedas para armar tus propias colecciones.
• Cápsulas del tiempo: escribe qué esperas de un título y léelo al terminarlo.
• Tarjetas para compartir lo que jugaste o viste.
• Textos grandes, lector de pantalla y animaciones que se pueden apagar.
• En español, inglés y japonés.

Constelar no reproduce películas ni series, y no incluye juegos: es para llevar la cuenta de los tuyos.

Datos de juegos: IGDB. Datos de películas y series: TMDB. Este producto usa la API de TMDB, pero no está avalado ni certificado por TMDB. Disponibilidad en streaming: JustWatch. Las marcas nombradas son de sus dueños.
```

### Inglés

**Nombre**

```text en-nombre
Constelar: Games & Movies
```

**Descripción breve**

```text en-breve
Your games, movies and series in a sky that grows with what you play and watch.
```

**Descripción completa**

```text en-completa
Everything you play and watch, under one sky.

Constelar keeps track of your video games, movies and series, and turns them into light. Every game you finish lights a star. Every title you watch leaves an ember around the sun.

TWO WORLDS IN ONE APP

Tsuki, the moon, keeps your video games: backlog, playing, finished and dropped, with your hours, your rating and your reviews.

Sunny, the sun, keeps your movies and series: to watch, watching and watched, episode by episode.

You go from one to the other with a tap, and everything changes with it: the sky, the colors and what each screen shows.

FIND WHAT TO PLAY AND WATCH

• Search thousands of games, movies, series and people.
• Filter by genre, era, console or streaming service.
• See which services in your country have each movie or series.
• Explore what's new, what's coming and titles like the ones you loved.
• Can't decide? Ask for a surprise, or for something you can finish in one night.

NEVER MISS A RELEASE

• A notice on the day a game you're waiting for comes out, or your series' next episode airs.
• A calendar with everything ahead.
• A widget with tonight's moon, your streak and what you're watching.

MOVE FORWARD AS YOU PLAY AND WATCH

• Earn Seron with your games and Solen with your movies and series, and level up in each world.
• Complete Journeys: new goals every week and every month, made to your measure.
• Win over the Usurpadores, 40 characters with stories of their own. They're earned by really playing and watching: nothing is for sale.
• Read the Chronicle of Constelar, which opens as you go.

TRULY YOURS

• Your library stays on your phone: open it without an account, even offline.
• Sign in with Google and it's on your other phones too.
• Bring what you already had on Steam, Letterboxd or IMDb.
• Save a backup whenever you like, and delete your account from the app.
• No ads.

AND ALSO

• Vaults for your own collections.
• Time capsules: write what you expect from a title and read it once you finish.
• Cards to share what you played or watched.
• Large text, screen reader support and animations you can turn off.
• In English, Spanish and Japanese.

Constelar doesn't play movies or series, and includes no games: it's for keeping track of yours.

Game data: IGDB. Movie and series data: TMDB. This product uses the TMDB API but is not endorsed or certified by TMDB. Streaming availability: JustWatch. The brands named belong to their owners.
```

### Japonés

Conviene que lo lea alguien que hable japonés antes de publicarlo.

**Nombre**

```text ja-nombre
Constelar:ゲームと映画の記録
```

**Descripción breve**

```text ja-breve
遊んだゲーム、観た映画やドラマが、あなただけの星空になる記録アプリ。
```

**Descripción completa**

```text ja-completa
遊んだものも、観たものも、ひとつの空に。

Constelarは、ゲーム、映画、ドラマを記録して光に変えるアプリです。ゲームをクリアするたびに星がひとつ灯り、作品を観るたびに太陽のまわりに火の粉が残ります。

ひとつのアプリに、ふたつの世界

月の「ツキ」はゲームの世界。積みゲー、プレイ中、クリア済み、中断したものを、プレイ時間、評価、レビューと一緒に残せます。

太陽の「サニー」は映画とドラマの世界。これから観るもの、視聴中、視聴済みを、1話ずつ記録できます。

タップひとつで切り替わり、空も色も画面の中身も変わります。

次の一本を見つける

• ゲーム、映画、ドラマ、人物を検索
• ジャンル、年代、ゲーム機、配信サービスで絞り込み
• お住まいの国でどの配信サービスにあるかを表示
• 新作、これからの公開、好きな作品に似たタイトルを探索
• 迷ったら「おまかせ」や、一晩で終わる作品を

見逃さない

• 待っているゲームの発売日や、ドラマの次の話の放送日にお知らせ
• これからの公開がわかるカレンダー
• 今日の月、連続記録、視聴中の作品を映すウィジェット

遊んで、観て、進む

• ゲームでセロン、映画とドラマでソレンを集め、それぞれの世界でレベルアップ
• 毎週、毎月あらわれる目標「旅路」
• それぞれに物語をもつ40人の「簒奪者」。本当に遊び、観ることでだけ出会えます。販売はありません
• 進むほどにひらく「コンステラール年代記」

あなたのもの

• 記録は端末に残り、アカウントなしでも、オフラインでも開けます
• Googleでログインすれば、ほかの端末でも同じ記録を
• Steam、Letterboxd、IMDbから取り込み
• いつでもバックアップ。アカウントの削除もアプリから
• 広告なし

そのほか

• 自分だけのコレクションを作る「保管庫」
• 期待を書いておき、終えたあとに読む「タイムカプセル」
• 遊んだもの、観たものを共有できるカード
• 大きな文字、読み上げ、アニメーションの停止に対応
• 日本語、英語、スペイン語

Constelarは映画やドラマを再生するアプリではなく、ゲームも含まれていません。あなたの記録のためのアプリです。

ゲームのデータ:IGDB。映画とドラマのデータ:TMDB。この製品はTMDB APIを使用していますが、TMDBによる承認や認定を受けたものではありません。配信情報:JustWatch。記載の商標は各所有者に帰属します。
```

### Novedades de la primera versión

```text es-novedades
La primera versión de Constelar. Guarda tus juegos, películas y series, y mira cómo crece tu cielo.
```

```text en-novedades
The first version of Constelar. Keep your games, movies and series, and watch your sky grow.
```

```text ja-novedades
Constelarの最初のバージョンです。ゲーム、映画、ドラマを記録して、あなたの空を育てましょう。
```

---

## 3. Imágenes

| Qué | Tamaño | Estado |
|---|---|---|
| Ícono | 512 × 512, PNG | Listo: `play/icono-512.png` |
| Imagen destacada | 1024 × 500, PNG o JPG sin transparencia | Lista en los tres idiomas: `play/es`, `play/en` y `play/ja`, `destacada.png` |
| Capturas de teléfono | de 2 a 8, vertical, 1080 × 1920 o más | Listas, 8 por idioma, numeradas en el orden de abajo |

Orden de las capturas, con su frase arriba:

1. Inicio en Tsuki: «Tus juegos encienden el cielo»
2. Inicio en Sunny: «Tus películas y series, bajo el sol»
3. La onda entre los dos: «Dos mundos, un toque»
4. Explorar: «Encuentra qué ver y qué jugar»
5. Ficha de un título: «Todo sobre cada uno, y dónde verlo»
6. El Cielo de Asobi: «Cada juego terminado, una estrella»
7. Usurpadores: «40 personajes que se ganan jugando y viendo»
8. Calendario: «Que no se te pase ningún estreno»

Son pantallas de la app de verdad. Las portadas y los pósters reales son de sus
dueños, así que los títulos, las portadas, las personas y las plataformas que
salen son inventados y dibujados para esto. Si el diseño cambia mucho antes de
publicar, hay que volver a hacerlas.

---

## 4. Seguridad de los datos

Respuestas según lo que hace la app y lo que dice la política de privacidad.

- **¿La app recopila datos?** Sí.
- **¿Van cifrados en el camino?** Sí.
- **¿Se puede pedir que se borren?** Sí: desde la app y en la página de arriba.
- **¿Se venden o se comparten?** No. Google los procesa por nosotros.

| Dato | Se recopila | Obligatorio | Para qué |
|---|---|---|---|
| Nombre, correo e identificador de la cuenta | Solo al entrar con Google | No | Funcionamiento, administrar la cuenta |
| Foto de perfil de Google (otra información personal) | Solo al entrar con Google | No | Administrar la cuenta |
| Reseñas, notas, listas y biblioteca (otro contenido del usuario) | Solo al entrar con Google | No | Funcionamiento |
| Búsquedas en la app | Sí, pasan por nuestro servidor y su registro técnico | Sí | Funcionamiento |
| Fallos y diagnóstico | Sí, sin la cuenta | Sí | Funcionamiento, corregir errores |
| Identificadores del dispositivo o de la instalación | Sí (avisos entre teléfonos, informes de errores, protección contra abusos) | Sí | Funcionamiento, seguridad |

No se recopila: ubicación, contactos, fotos o archivos del teléfono, mensajes,
salud, ni datos de pago. El país sale del idioma y la región configurados, no de
la ubicación.

---

## 5. Los demás formularios

- **Anuncios:** no tiene.
- **Acceso a la app:** se usa sin cuenta. Entrar con Google solo agrega la copia en
  la nube.
- **Público:** de 13 años en adelante. No está dirigida a niños, igual que dice la
  política de privacidad.
- **Clasificación por edad** (cuestionario IARC, «otro tipo de app»):
  - Violencia, sexo, drogas o lenguaje fuerte: responder mirando los
    personajes. Los juegos y películas eróticos no salen, pero hay portadas y
    pósters de otros títulos para mayores.
  - Los usuarios interactúan o comparten contenido entre ellos: no, mientras las
    Bóvedas públicas estén escondidas.
  - Comparte la ubicación: no.
  - Compras digitales: no.
  - Apuestas o premios al azar: no. Los personajes tienen rareza, pero se ganan
    por condiciones, nunca por azar ni con dinero.
- **App de noticias, de salud, financiera o de gobierno:** no.
