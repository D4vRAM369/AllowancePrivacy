import 'package:budget_simple/struct/database_global.dart';
import 'package:flutter/material.dart';

/// Version these notes describe. Change it together with the notes: the panel
/// opens by itself once for each value. Keep CHANGELOG.md in step.
const whatsNewVersion = '0.3.0';
const _seenKey = 'whatsNewSeen';

typedef _Item = (IconData, String, String);

const List<_Item> _spanish = [
  (
    Icons.mic_none_rounded,
    'Notas de voz',
    'Hasta un minuto por movimiento, con pausa y barra de progreso. Se guardan cifradas, nunca como archivo de audio.'
  ),
  (
    Icons.schedule_rounded,
    'Fecha y hora',
    'Cámbialas en cualquier movimiento con el icono del reloj.'
  ),
  (
    Icons.upcoming_outlined,
    'Pagos futuros',
    'Restan el día del cobro. Mientras tanto ves cuánto tienes comprometido.'
  ),
  (
    Icons.event_repeat_outlined,
    'Suscripciones',
    'Con categoría, icono y cobro automático. Están en Ajustes.'
  ),
  (
    Icons.key_rounded,
    'Contraseña de copias',
    'Con pista y un código de recuperación para restaurar toda la app.'
  ),
  (
    Icons.folder_zip_outlined,
    'CSV en ZIP cifrado',
    'Protegido con contraseña y compatible con 7-Zip.'
  ),
];

const List<_Item> _english = [
  (
    Icons.mic_none_rounded,
    'Voice notes',
    'Up to one minute per transaction, with pause and a seek bar. Stored encrypted, never as an audio file.'
  ),
  (
    Icons.schedule_rounded,
    'Date and time',
    'Change them on any transaction with the clock icon.'
  ),
  (
    Icons.upcoming_outlined,
    'Upcoming payments',
    'Deducted on the day they are due. Until then you see how much is committed.'
  ),
  (
    Icons.event_repeat_outlined,
    'Subscriptions',
    'With category, icon and automatic charges. Find them in Settings.'
  ),
  (
    Icons.key_rounded,
    'Backup password',
    'With a hint and a recovery code that restores the whole app.'
  ),
  (
    Icons.folder_zip_outlined,
    'CSV in an encrypted ZIP',
    'Password-protected and compatible with 7-Zip.'
  ),
];

/// Opens the panel on the first launch after installing or updating.
Future<void> showWhatsNewOnce(BuildContext context) async {
  if (sharedPreferences.getString(_seenKey) == whatsNewVersion) return;
  await sharedPreferences.setString(_seenKey, whatsNewVersion);
  if (context.mounted) await showWhatsNew(context);
}

Future<void> showWhatsNew(BuildContext context) {
  final spanish = language.startsWith('es');
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (context) {
      final theme = Theme.of(context);
      return SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Text(
                  spanish
                      ? 'Novedades de la $whatsNewVersion'
                      : "What's new in $whatsNewVersion",
                  style: theme.textTheme.headlineSmall),
            ),
            const SizedBox(height: 8),
            Flexible(
              child: SingleChildScrollView(
                child: Column(children: [
                  for (final (icon, title, text)
                      in spanish ? _spanish : _english)
                    ListTile(
                      contentPadding:
                          const EdgeInsets.symmetric(horizontal: 24),
                      leading: Icon(icon, color: theme.colorScheme.primary),
                      title: Text(title),
                      subtitle: Text(text),
                    ),
                ]),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
              child: FilledButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(spanish ? 'Entendido' : 'Got it')),
            ),
          ],
        ),
      );
    },
  );
}
