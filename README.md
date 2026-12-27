<p align="center"><img src="assets/branding/logo-256.png" width="128" alt="Allowance Privacy icon"></p>

<h1 align="center">Allowance Privacy</h1>

<p align="center"><b>Español</b> · <a href="README-EN.md">English</a></p>

<p align="center">
  <a href="https://github.com/D4vRAM369/AllowancePrivacy/releases/latest"><img src="https://img.shields.io/github/v/release/D4vRAM369/AllowancePrivacy?label=versi%C3%B3n&color=355CA8" alt="Última versión"></a>
  <a href="https://github.com/D4vRAM369/AllowancePrivacy/releases"><img src="https://img.shields.io/github/downloads/D4vRAM369/AllowancePrivacy/total?label=descargas&color=355CA8" alt="Descargas"></a>
  <a href="https://github.com/D4vRAM369/AllowancePrivacy/releases/latest"><img src="https://img.shields.io/badge/Android-4.4%2B-3DDC84?logo=android&logoColor=white" alt="Android 4.4+"></a>
  <a href="https://flutter.dev"><img src="https://img.shields.io/badge/Flutter-3.19.6-02569B?logo=flutter&logoColor=white" alt="Flutter 3.19.6"></a>
  <a href="PRIVACY.md"><img src="https://img.shields.io/badge/Internet-sin_permiso-2E7D32" alt="Sin permiso de Internet"></a>
  <a href="#copias-y-exportación"><img src="https://img.shields.io/badge/copias-AES--256--GCM_%2B_Argon2id-6A1B9A" alt="Copias: AES-256-GCM + Argon2id"></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/licencia-GPL--3.0-blue" alt="Licencia GPL-3.0"></a>
</p>

Fork Android de [Allowance](https://github.com/jameskokoska/Allowance) centrado en proteger tu información financiera. Se instala junto a la app original (`dev.d4vram.allowanceenhanced`) y conserva todas sus funciones de presupuesto. Origen, cambios y licencia: [FORK_NOTICE.md](FORK_NOTICE.md) (GPL-3.0).

**Fork creado y mantenido por [D4vRAM369](https://github.com/D4vRAM369)**, sobre el trabajo original de [James Kokoska](https://github.com/jameskokoska) y colaboradores de Allowance. Contacto: [d4vram369@proton.me](mailto:d4vram369@proton.me) · [Telegram](https://t.me/D4vRAM369).

[![Buy Me a Coffee](https://img.buymeacoffee.com/button-api/?text=Buy%20me%20a%20coffee&emoji=☕&slug=D4vRAM369&button_colour=5F7FFF&font_colour=ffffff&font_family=Inter&outline_colour=000000&coffee_colour=FFDD00)](https://www.buymeacoffee.com/D4vRAM369)

Si te gusta la base, apoya también al autor original: [ko-fi.com/dapperappdeveloper](https://ko-fi.com/dapperappdeveloper).

## Descargar

APK firmado en [Releases](https://github.com/D4vRAM369/AllowancePrivacy/releases). Cada versión incluye las huellas SHA-256 del certificado y del APK para verificarlas.

**Al actualizar** desde la 0.2.0, instala el APK encima sin desinstalar y haz antes una copia: la base de datos cambia de formato y no se puede volver atrás conservando los datos.

## Qué añade

### Privacidad

- **Bloqueo de la app:** PIN de 6–8 dígitos (solo se guarda un hash Argon2id), huella del sistema y bloqueo automático al salir (inmediato, 30 s, 1 min o 5 min). Espera creciente tras 5 fallos.
- **Ocultar importes:** botón de ojo en la pantalla principal y ajuste para mostrar `••••` al abrir.
- **Pantalla protegida:** miniatura oculta en apps recientes (Android 13+, activo por defecto) y bloqueo opcional de capturas.
- **Sin red:** la versión release no tiene permiso `INTERNET` ni telemetría. Se retiraron compras, reseñas y promociones heredadas.

### Movimientos

- **Notas de voz:** una por movimiento, de hasta un minuto, con pausa y barra de progreso (Android 6+). Cifradas y nunca guardadas como archivo de audio. Al llegar al minuto se guardan solas.
- **Pagos futuros:** restan el día del cobro y, mientras tanto, ves cuánto tienes comprometido.
- **Suscripciones:** semanales, mensuales o anuales, con categoría, icono y cobro automático.
- **Edición:** descripción, fecha y hora de cada movimiento.

### Copias y exportación

| Formato | Protección | Contenido |
|---|---|---|
| Backup completo | AES-256-GCM + Argon2id | Presupuesto, movimientos, notas de voz, suscripciones y ajustes básicos (moneda, idioma, modo claro u oscuro y vibración) |
| AutoBackup | Siempre cifrado | Igual, en la carpeta que elijas |
| Backup sin cifrar | Ninguna | Igual, sin notas de voz |
| CSV en ZIP | AES-256, compatible con 7-Zip | Solo movimientos |
| CSV | Ninguna | Solo movimientos |

La contraseña de copias admite una pista y genera un **código de recuperación** que se muestra una sola vez. El ZIP protege su contraseña peor que el backup completo: usa una distinta. Ninguna copia guarda el PIN ni los recordatorios, y todo queda fuera del backup en la nube de Android.

**Dónde está:** toca un movimiento para añadir una nota de voz o cambiar la fecha. El resto, en Ajustes → *Suscripciones*, *Privacidad y seguridad*, *Copias y datos* y *Novedades*.

Cambios por versión: [CHANGELOG.md](CHANGELOG.md). Política de privacidad: [PRIVACY.md](PRIVACY.md).

## ¿Y por qué no Cashew?

Esta aplicación tiene una versión mucho más trabajada y completa del mismo desarrollador, llamada [Cashew](https://github.com/jameskokoska/Cashew), y es una app increíble por la cual he pagado suscripción mensual y recomiendo, pero me gusta el minimalismo de Allowance, solo que echaba en falta opciones de privacidad en esta.

## Límites conocidos

- Salvo las notas de voz, la base de datos local no está cifrada: el bloqueo protege contra quien coge el móvil desbloqueado, no contra un dispositivo con root.
- Si olvidas el PIN y no tienes la huella activada, no hay recuperación: solo tus copias de seguridad. Si pierdes la contraseña de una copia y también su código de recuperación, no se puede descifrar.
- Una huella nueva añadida al sistema también desbloquea la app.

## Compilar

Flutter 3.19.6 (Dart 3.3.4), Android SDK 34 y JDK 17.

```bash
cd budget_simple
flutter pub get
flutter test
cd android
JAVA_HOME=/ruta/al/jdk17 ./gradlew assembleDebug
```

`flutter build` puede elegir el JDK de Android Studio, incompatible con Gradle 7.5; por eso se usa `gradlew` con JDK 17. Para release, crea tu propio `android/key.properties` y keystore (ignorados por Git).

El README original de Allowance sigue a continuación; sus enlaces y capturas pertenecen al proyecto original.

---

<h1 align="center" style="font-size:28px; line-height:1"><b>Allowance</b></h1>

<a href="https://allowance-track.web.app/">
  <div align="center">
    <img alt="Icon" src="promotional/README/icon.png" width="150px">
  </div>
</a>

<br />

<div align="center">
  <a href="https://apps.apple.com/us/app/allowance/id6463812712">
    <img alt="iOS App Store Badge" src="promotional/README/app-store-badge.png" height="60px">
  </a>
  <a href="https://play.google.com/store/apps/details?id=com.budget.allowance">
    <img alt="Google Play Badge" src="promotional/README/google-play-badge.png" height="60px">
  </a>
  <a href="https://github.com/jameskokoska/Allowance/releases/">
    <img alt="GitHub Badge" src="promotional/README/github-badge.png" height="60px">
  </a>
  <a href="https://allowance-track.web.app/">
    <img alt="PWA Badge" src="promotional/README/pwa-badge.png" height="60px">
  </a>
</div>

<br />


## Overview
Allowance uses a calculator-like interface to let you track your spending habits in a unique and simple way. Discover a budget that works for you and narrow down extra spending habits. It is built using Flutter, Dart, and SQL.

## Featured
Allowance was featured on [YouTube](https://www.youtube.com/watch?v=uwY6-5CHj44&t=336s)!
Thanks [Sam Beckman](https://www.youtube.com/@sambeckman)!

<a href="https://www.youtube.com/watch?v=uwY6-5CHj44&t=336s">
  <div align="center">
    <img width="80%" src="promotional/README/review-video-thumbnail.png" alt="Review Video">
  </div>
</a>

<br>

| ![Screenshot 1](promotional/PlayStore/Frame1.png) | ![Screenshot 2](promotional/PlayStore/Frame2.png) | ![Screenshot 3](promotional/PlayStore/Frame3.png) |
| ------------- | ------------- | ------------- |
| ![Screenshot 4](promotional/PlayStore/Frame4.png) | ![Screenshot 5](promotional/PlayStore/Frame5.png) |  |


## Features
- Set a spending goal for a given period of time
- Track transactions and see how much you have left to spend
- Readjust your budget at the end of each period
- Material You theming with custom accent colors

## Usage
To use the app, simply set a spending goal and track your transactions. You can readjust your budget at the end of each period to ensure you're on track with your financial goals.

## Technologies
* [Flutter](https://flutter.dev/) (v3.19.6)
* [Dart](https://dart.dev/)
* [SQL](https://drift.simonbinder.eu/)

## Releases
### iOS: App Store
An App Store release is available at https://apps.apple.com/us/app/allowance/id6463812712
### Android: Google Play
A Google Play release is available at https://play.google.com/store/apps/details?id=com.budget.allowance
### GitHub: Android
The open source GitHub release for Android is available at https://github.com/jameskokoska/Allowance/releases/
### Web App
A web app version of Allowance is available at https://allowance-track.web.app/

## Supported Languages
Allowance is currently available in the following languages:

- English
- French
- Spanish
- Chinese (Simplified)
- Hindi
- Arabic
- Portuguese
- Russian
- Japanese
- German
- Korean
- Turkish
- Italian
- Vietnamese
- Polish
- Dutch
- Thai
- Czech
