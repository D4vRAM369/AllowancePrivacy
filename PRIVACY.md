# Política de privacidad · Privacy Policy

**Allowance Privacy** · Última actualización / Last updated: 2026-12-27 · Versión 0.3.0

[Español](#español) · [English](#english)

---

## Español

### Resumen

Allowance Privacy no recoge, envía ni vende ningún dato. No hay cuentas, anuncios, analíticas ni telemetría. La versión publicada **no tiene permiso de acceso a Internet**, así que no puede enviar nada a ningún servidor.

### Qué datos guarda y dónde

Todo se guarda **solo en tu dispositivo**, dentro del espacio privado de la app:

- **Presupuesto y movimientos** (importe, descripción, fecha y categoría) y **suscripciones**, en una base de datos local.
- **Notas de voz**, si las grabas: nunca se escriben como archivo de audio. Se cifran con AES-256-GCM y una clave del almacén de claves de Android antes de guardarse.
- **Ajustes**: moneda, idioma, tema, vibración, recordatorios y opciones de privacidad.
- **PIN de bloqueo**: nunca se guarda el PIN, solo una huella criptográfica irreversible (Argon2id con sal) y el contador de intentos fallidos.

Salvo las notas de voz, la base de datos local no está cifrada; la protege el aislamiento de Android entre apps. Estos datos están excluidos de la copia en la nube de Android y de la transferencia entre dispositivos.

### Huella dactilar

La comprobación la hace Android. La app solo recibe si ha sido correcta o no; nunca accede a tu huella.

### Copias de seguridad y exportaciones

Solo se crean cuando tú lo decides, en el archivo o carpeta que tú eliges:

- **CSV**: movimientos sin cifrar, para usarlos en otras apps. No incluye notas de voz. También puedes exportarlo en un ZIP con contraseña (AES-256); el formato ZIP protege la contraseña peor que el backup completo.
- **Backup completo**: cifrado con tu contraseña (AES-256-GCM + Argon2id), salvo que elijas expresamente no cifrarlo; en ese caso no incluye las notas de voz. También se abre con el código de recuperación, que solo se muestra una vez y no se guarda. La pista de contraseña, si la pones, va sin cifrar dentro del archivo.
- **AutoBackup**: siempre cifrado, en la carpeta que elijas. La clave se protege con el almacén de claves de Android; tu contraseña no se guarda.

Si guardas esos archivos en una carpeta sincronizada (por ejemplo, Google Drive), el servicio que elijas se rige por su propia política.

### Permisos

| Permiso | Para qué |
|---|---|
| Biometría | Desbloquear la app con tu huella, si lo activas |
| Micrófono | Grabar notas de voz; se pide la primera vez que tocas el micrófono |
| Notificaciones, vibración y arranque | Recordatorios diarios locales, que no contienen importes, y reprogramarlos tras reiniciar |

### Enlaces externos

Los enlaces de Ajustes (GitHub, donaciones, contacto) se abren en tu navegador o en otra app y se rigen por sus propias políticas. La app no les envía ningún dato.

### Menores

La app no recoge datos de nadie, tampoco de menores.

### Cambios y contacto

Los cambios en esta política quedan registrados en el historial de este repositorio.
Contacto: [d4vram369@proton.me](mailto:d4vram369@proton.me) · [Telegram](https://t.me/D4vRAM369)

---

## English

### Summary

Allowance Privacy does not collect, send or sell any data. There are no accounts, ads, analytics or telemetry. The released version **has no Internet permission**, so it cannot send anything to any server.

### What is stored and where

Everything stays **only on your device**, inside the app's private storage:

- **Budget and transactions** (amount, description, date and category) and **subscriptions**, in a local database.
- **Voice notes**, if you record any: never written as an audio file. They are encrypted with AES-256-GCM and an Android Keystore key before being stored.
- **Settings**: currency, language, theme, haptics, reminders and privacy options.
- **Lock PIN**: the PIN itself is never stored, only an irreversible cryptographic hash (salted Argon2id) and the failed-attempt counter.

Except for voice notes, the local database is not encrypted; it is protected by Android's app sandbox. This data is excluded from Android cloud backup and device-to-device transfer.

### Fingerprint

Android performs the check. The app only learns whether it succeeded; it never accesses your fingerprint.

### Backups and exports

They are created only when you decide, in the file or folder you choose:

- **CSV**: unencrypted transactions, for use in other apps. Voice notes are not included. You can also export it as a password-protected ZIP (AES-256); the ZIP format protects the password less than the full backup does.
- **Full backup**: encrypted with your password (AES-256-GCM + Argon2id), unless you explicitly choose not to encrypt it; in that case voice notes are left out. It also opens with the recovery code, which is shown once and not stored. The password hint, if you set one, is stored unencrypted inside the file.
- **AutoBackup**: always encrypted, in the folder you choose. The key is protected by the Android Keystore; your password is not stored.

If you save those files to a synced folder (for example, Google Drive), the service you choose is governed by its own policy.

### Permissions

| Permission | Purpose |
|---|---|
| Biometrics | Unlock the app with your fingerprint, if enabled |
| Microphone | Record voice notes; requested the first time you tap the microphone |
| Notifications, vibration and boot | Local daily reminders, which contain no amounts, rescheduled after a restart |

### External links

Links in Settings (GitHub, donations, contact) open in your browser or another app and are governed by their own policies. The app sends them no data.

### Children

The app collects no data from anyone, including children.

### Changes and contact

Changes to this policy are recorded in this repository's history.
Contact: [d4vram369@proton.me](mailto:d4vram369@proton.me) · [Telegram](https://t.me/D4vRAM369)
