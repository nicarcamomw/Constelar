# Constelar

Tu universo de videojuegos y películas, en dos ambientes:

- **Tsuki**, la luna brillante: tus videojuegos. Cada juego que terminas se
  enciende como estrella en tu cielo, y cada partida genera Seron, la energía
  que alimenta a Tsuki.
- **Sunny**, el planeta solar: tus películas *(en construcción)*.

- [Plan de trabajo](docs/PLAN.md)
- [Canon](docs/CANON.md)
- [Dos ambientes: Tsuki (juegos) y Sunny (películas)](docs/DOS_AMBIENTES.md)

## Desarrollo

```sh
flutter pub get
flutter run
```

Vista rápida en el navegador: `flutter build web` y luego `node tool/serve_web.mjs`.

## Releases

- Cada push a `main` publica un APK de prueba en Releases (`apk-N`).
- La app de iPhone sale en la prerelease `ios-latest`, y en TestFlight si están
  las llaves de Apple: [cómo instalarla](docs/IOS.md).
- Release Please mantiene un PR con la próxima versión según los commits
  (`feat:`, `fix:`…). Al mergearlo se crea el tag `vX.Y.Z` con su APK y AAB.
- La llave de firma va cifrada en `android/app/release-keystore.jks.enc`; la
  abre el secreto `ANDROID_KEYSTORE_PASSWORD`.
