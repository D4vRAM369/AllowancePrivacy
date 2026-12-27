# Changelog

[Español](#español) · [English](#english)

## Español

### [0.3.0] - 2026-12-27

**Añadido**

- **Notas de voz** de hasta un minuto en cada movimiento, con reproductor integrado: pausa y barra de progreso. Se cifran con AES-256-GCM y una clave de Android Keystore; nunca se escriben como archivo de audio.
- **Editar la fecha y la hora** de cualquier movimiento.
- **Pagos futuros:** restan el día del cobro y, mientras tanto, se muestran como importe comprometido.
- **Suscripciones** semanales, mensuales o anuales, con categorías e iconos.
- **Contraseña de copias** con pista y código de recuperación. Las copias cifradas incluyen notas de voz y suscripciones.
- **CSV en ZIP cifrado** (AES-256), compatible con 7-Zip.
- **Panel de novedades** al instalar o actualizar, y en Ajustes.

**Cambiado**

- Nuevo permiso de micrófono, que solo se pide al grabar la primera nota.
- La base de datos pasa a la versión 2. Las copias de la 0.2.0 se pueden restaurar en la 0.3.0, pero no al revés. Haz una copia antes de actualizar.

### [0.2.0] - 2026-10-26

- Primera versión pública: PIN y huella, ocultar importes, pantalla protegida, copias cifradas, CSV y sin permiso de Internet.

---

## English

### 0.3.0 - 2026-12-27

**Added**

- **Voice notes** of up to one minute on each transaction, with an inline player: pause and seek bar. Encrypted with AES-256-GCM and an Android Keystore key; never written as an audio file.
- **Edit the date and time** of any transaction.
- **Upcoming payments:** deducted on the day they are due and shown as a committed amount until then.
- **Subscriptions**, weekly, monthly or yearly, with categories and icons.
- **Backup password** with a hint and a recovery code. Encrypted backups include voice notes and subscriptions.
- **CSV in an encrypted ZIP** (AES-256), compatible with 7-Zip.
- **What's new panel** after installing or updating, and in Settings.

**Changed**

- New microphone permission, requested only when you record your first note.
- The database moves to version 2. Backups from 0.2.0 can be restored in 0.3.0, but not the other way round. Make a backup before updating.

### 0.2.0 - 2026-10-26

- First public version: PIN and fingerprint, hidden amounts, protected screen, encrypted backups, CSV and no Internet permission.
