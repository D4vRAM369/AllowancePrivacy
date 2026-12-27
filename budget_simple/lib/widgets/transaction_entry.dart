import 'package:budget_simple/database/tables.dart';
import 'package:budget_simple/struct/database_global.dart';
import 'package:budget_simple/struct/functions.dart';
import 'package:intl/intl.dart';

import 'package:budget_simple/struct/categories.dart';
import 'package:budget_simple/widgets/pick_date_time.dart';
import 'package:budget_simple/widgets/tappable.dart';
import 'package:budget_simple/widgets/voice_note.dart';
import 'package:budget_simple/widgets/text_font.dart';
import 'package:flutter/material.dart';

class TransactionEntry extends StatelessWidget {
  const TransactionEntry({super.key, required this.transaction});
  final Transaction transaction;
  @override
  Widget build(BuildContext context) {
    const double maxWidth = 450;
    return Tappable(
      onTap: () async {
        String? result = await showDialog<String>(
          context: context,
          builder: (_) => _TransactionDialog(transaction: transaction),
        );
        if (!context.mounted) return;
        if (result == "Edit") {
          await showDialog<void>(
            context: context,
            barrierDismissible: false,
            builder: (context) =>
                _EditTransactionNameDialog(transaction: transaction),
          );
        } else if (result == "Delete") {
          await database.deleteTransaction(
            transaction.id,
            context: context,
          );
        }
      },
      child: Column(
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: maxWidth),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  if (transaction.icon != null)
                    Padding(
                      padding: const EdgeInsets.only(right: 12),
                      child: Icon(subscriptionIcons[transaction.icon],
                          semanticLabel: categoryLabels[transaction.category],
                          color: Theme.of(context).colorScheme.secondary),
                    ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        TextFont(
                          text: DateFormat('MMM d, yyyy')
                              .format(transaction.dateCreated),
                          fontSize: 22,
                          maxLines: 5,
                          fontWeight: FontWeight.bold,
                        ),
                        const SizedBox(height: 3),
                        Row(children: [
                          TextFont(
                            text: DateFormat('h:mma')
                                .format(transaction.dateCreated),
                            fontSize: 16,
                            maxLines: 5,
                          ),
                          if (transaction.voiceMs != null)
                            Padding(
                              padding: const EdgeInsets.only(left: 6),
                              child: Icon(Icons.mic_none_rounded,
                                  size: 16,
                                  semanticLabel: 'Con nota de voz',
                                  color:
                                      Theme.of(context).colorScheme.secondary),
                            ),
                        ]),
                      ],
                    ),
                  ),
                  const SizedBox(width: 15),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        TextFont(
                          text: formatAmount(
                              removeNegativeZero(transaction.amount * -1)),
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          textAlign: TextAlign.right,
                          maxLines: 5,
                          textColor: getTransactionAmountColor(
                              context, transaction.amount * -1),
                        ),
                        Padding(
                          padding: const EdgeInsets.only(top: 3),
                          child: transaction.name != ""
                              ? TextFont(
                                  text: transaction.name,
                                  fontSize: 16,
                                  maxLines: 5,
                                  textAlign: TextAlign.right,
                                )
                              : const SizedBox.shrink(),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          Container(
            height: 2,
            color: Theme.of(context)
                .colorScheme
                .onTertiaryContainer
                .withOpacity(0.1),
          )
        ],
      ),
    );
  }
}

/// Details of one movement. Date and voice note are edited in place; the
/// caller handles the 'Edit' and 'Delete' results.
class _TransactionDialog extends StatefulWidget {
  const _TransactionDialog({required this.transaction});
  final Transaction transaction;

  @override
  State<_TransactionDialog> createState() => _TransactionDialogState();
}

class _TransactionDialogState extends State<_TransactionDialog> {
  late DateTime date = widget.transaction.dateCreated;
  bool recording = false;
  String? error;

  Future<void> _editDate() async {
    final picked = await pickDateTime(context, date);
    if (picked == null || !mounted) return;
    try {
      final updated =
          await database.updateTransactionDate(widget.transaction.id, picked);
      if (!mounted) return;
      setState(() {
        if (updated == 0) {
          error = 'El movimiento ya no está disponible.';
        } else {
          date = picked;
          error = null;
        }
      });
    } catch (_) {
      if (mounted) setState(() => error = 'No se pudo guardar la fecha.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final transaction = widget.transaction;
    final colors = Theme.of(context).colorScheme;
    return PopScope(
      canPop: !recording,
      child: AlertDialog(
        title: const TextFont(text: 'Transaction', fontSize: 23, maxLines: 3),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextFont(
                maxLines: 2,
                fontSize: 22,
                fontWeight: FontWeight.bold,
                text: formatAmount(removeNegativeZero(transaction.amount * -1)),
                textColor: getTransactionAmountColor(
                    context, transaction.amount * -1),
              ),
              if (transaction.name != "") ...[
                const SizedBox(height: 3),
                TextFont(text: transaction.name, fontSize: 16, maxLines: 2),
              ],
              if (transaction.category != null) ...[
                const SizedBox(height: 3),
                Text(categoryLabels[transaction.category] ?? '',
                    style: TextStyle(color: colors.secondary)),
              ],
              const SizedBox(height: 14),
              Row(children: [
                IconButton.filledTonal(
                  tooltip: 'Cambiar fecha y hora',
                  onPressed: recording ? null : _editDate,
                  icon: const Icon(Icons.schedule_rounded),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(formatDateTime(date)),
                      if (date.isAfter(DateTime.now()))
                        Text('Pago futuro: contará ese día',
                            style: TextStyle(
                                fontSize: 12, color: colors.secondary)),
                    ],
                  ),
                ),
              ]),
              const SizedBox(height: 6),
              VoiceNoteRow(
                transaction: transaction,
                onRecording: (value) => setState(() => recording = value),
              ),
              if (error != null)
                Text(error!, style: TextStyle(color: colors.error)),
            ],
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed:
                recording ? null : () => Navigator.pop(context, 'Cancel'),
            child: TextFont(
                text: 'Cancel', textColor: colors.primary, fontSize: 15),
          ),
          TextButton(
            onPressed: recording ? null : () => Navigator.pop(context, 'Edit'),
            child: const Text('Editar descripción'),
          ),
          TextButton(
            onPressed:
                recording ? null : () => Navigator.pop(context, 'Delete'),
            child:
                TextFont(text: 'Delete', textColor: colors.error, fontSize: 15),
          ),
        ],
      ),
    );
  }
}

double removeNegativeZero(double number) {
  if (number.abs() == 0) {
    return 0;
  }
  return number;
}

Color? getTransactionAmountColor(BuildContext context, double amount) {
  if (amount > 0) {
    return Theme.of(context).brightness == Brightness.light
        ? Colors.green[600]
        : Colors.green[300];
  } else if (amount < 0) {
    return Theme.of(context).brightness == Brightness.light
        ? const Color(0xFFCE5959)
        : Colors.red[300];
  }
  return null;
}

class _EditTransactionNameDialog extends StatefulWidget {
  const _EditTransactionNameDialog({required this.transaction});
  final Transaction transaction;

  @override
  State<_EditTransactionNameDialog> createState() =>
      _EditTransactionNameDialogState();
}

class _EditTransactionNameDialogState
    extends State<_EditTransactionNameDialog> {
  late final TextEditingController controller;
  bool saving = false;
  String? error;

  @override
  void initState() {
    super.initState();
    controller = TextEditingController(text: widget.transaction.name);
  }

  @override
  void dispose() {
    // The route disposes its fields after its transition, not when Save is tapped.
    controller.dispose();
    super.dispose();
  }

  Future<void> save() async {
    final name = controller.text;
    if (name.length > 1000 || name.contains('\u0000')) {
      setState(() =>
          error = 'Usa como máximo 1000 caracteres y sin caracteres nulos.');
      return;
    }
    setState(() {
      saving = true;
      error = null;
    });
    try {
      final updated =
          await database.updateTransactionName(widget.transaction.id, name);
      if (!mounted) return;
      setState(() => saving = false);
      if (updated == 0) {
        setState(() => error = 'El movimiento ya no está disponible.');
        return;
      }
      Navigator.pop(context);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        saving = false;
        error = 'No se pudo guardar la descripción. Vuelve a intentarlo.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !saving,
      child: AlertDialog(
        title: const Text('Editar descripción'),
        content: SingleChildScrollView(
          child: TextField(
            controller: controller,
            autofocus: true,
            enabled: !saving,
            maxLength: 1000,
            minLines: 1,
            maxLines: 4,
            decoration:
                InputDecoration(labelText: 'Descripción', errorText: error),
          ),
        ),
        actions: [
          TextButton(
            onPressed: saving ? null : () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: saving ? null : save,
            child: Text(saving ? 'Guardando…' : 'Guardar'),
          ),
        ],
      ),
    );
  }
}
