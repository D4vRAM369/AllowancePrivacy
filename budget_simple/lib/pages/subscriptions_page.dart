import 'package:budget_simple/database/tables.dart';
import 'package:budget_simple/struct/categories.dart';
import 'package:budget_simple/struct/database_global.dart';
import 'package:budget_simple/struct/functions.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

double monthlyCost(Subscription sub) => switch (sub.frequency) {
      'weekly' => sub.amount * 52 / 12,
      'yearly' => sub.amount / 12,
      _ => sub.amount,
    };

class SubscriptionsPage extends StatelessWidget {
  const SubscriptionsPage({super.key});

  void _edit(BuildContext context, [Subscription? sub]) =>
      Navigator.of(context).push(MaterialPageRoute<void>(
          builder: (_) => SubscriptionEditor(subscription: sub)));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Suscripciones')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _edit(context),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Añadir'),
      ),
      body: StreamBuilder<List<Subscription>>(
        stream: database.watchSubscriptions(),
        builder: (context, snapshot) {
          final subs = snapshot.data;
          if (subs == null) return const SizedBox.shrink();
          if (subs.isEmpty) {
            return const Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                  'Añade tus pagos periódicos. Cada uno aparecerá en Próximos pagos y se anotará solo el día del cobro.'),
            );
          }
          final total = subs.fold<double>(0, (sum, s) => sum + monthlyCost(s));
          final colors = Theme.of(context).colorScheme;
          return ListView(
            padding: const EdgeInsets.only(bottom: 96),
            children: [
              ListTile(
                title: const Text('Media mensual'),
                trailing: Text(formatAmount(total),
                    style: const TextStyle(
                        fontSize: 20, fontWeight: FontWeight.bold)),
              ),
              for (final category in categoryLabels.entries)
                if (subs.any((s) => s.category == category.key)) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
                    child: Text(category.value,
                        style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: colors.primary)),
                  ),
                  for (final sub
                      in subs.where((s) => s.category == category.key))
                    ListTile(
                      leading: CircleAvatar(
                        backgroundColor: colors.secondaryContainer,
                        foregroundColor: colors.onSecondaryContainer,
                        child: Icon(subscriptionIcons[sub.icon]),
                      ),
                      title: Text(sub.name),
                      subtitle: Text(
                          '${frequencyLabels[sub.frequency]} · próximo ${DateFormat('MMM d, yyyy').format(sub.nextDate)}'),
                      trailing: Text(formatAmount(sub.amount)),
                      onTap: () => _edit(context, sub),
                    ),
                ],
            ],
          );
        },
      ),
    );
  }
}

class SubscriptionEditor extends StatefulWidget {
  const SubscriptionEditor({super.key, this.subscription});
  final Subscription? subscription;

  @override
  State<SubscriptionEditor> createState() => _SubscriptionEditorState();
}

class _SubscriptionEditorState extends State<SubscriptionEditor> {
  late final old = widget.subscription;
  late final name = TextEditingController(text: old?.name);
  late final amount = TextEditingController(
      text: old?.amount.toString().replaceAll('.', getDecimalSeparator()));
  late String category = old?.category ?? 'streaming';
  late String icon = old?.icon ?? categoryIcons[category]!;
  late String frequency = old?.frequency ?? 'monthly';
  late DateTime next = old?.nextDate ?? DateTime.now();
  late bool iconChosen = old != null;
  bool saving = false;
  String? nameError;
  String? amountError;
  String? error;

  @override
  void dispose() {
    name.dispose();
    amount.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final today = DateUtils.dateOnly(DateTime.now());
    final picked = await showDatePicker(
      context: context,
      initialDate: next.isBefore(today) ? today : next,
      firstDate: today,
      lastDate: DateTime(today.year + 10, 12, 31),
    );
    if (picked == null || !mounted || DateUtils.isSameDay(picked, next)) return;
    // Midnight would fall before an allowance reset made that same day, so the
    // charge would be missing from the new period. Today means right now.
    setState(() => next = picked == today
        ? DateTime.now()
        : DateTime(picked.year, picked.month, picked.day, 12));
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() {
      saving = true;
      error = null;
    });
    try {
      await action();
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        saving = false;
        error = 'No se pudieron guardar los cambios. Vuelve a intentarlo.';
      });
    }
  }

  Future<void> _save() async {
    final label = name.text.trim();
    final value = double.tryParse(amount.text.trim().replaceAll(',', '.'));
    setState(() {
      nameError = label.isEmpty ? 'Escribe un nombre.' : null;
      amountError =
          value == null || !value.isFinite || value <= 0 || value >= MAX_AMOUNT
              ? 'Escribe un importe mayor que cero.'
              : null;
    });
    if (nameError != null || amountError != null) return;
    await _run(() => database.saveSubscription(SubscriptionsCompanion(
          id: old == null ? const Value.absent() : Value(old!.id),
          name: Value(label),
          amount: Value(value!),
          category: Value(category),
          icon: Value(icon),
          frequency: Value(frequency),
          nextDate: Value(next),
          // Moving the date picks a new day of the month; otherwise keep it.
          anchorDay: Value(
              old != null && old!.nextDate == next ? old!.anchorDay : next.day),
        )));
  }

  Future<void> _delete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Eliminar suscripción'),
        content: const Text(
            'Se quitará su próximo pago. Los cobros ya anotados se conservan.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancelar')),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Eliminar')),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      await _run(() => database.deleteSubscription(old!.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    const gap = SizedBox(height: 20);
    return Scaffold(
      appBar: AppBar(
        title: Text(old == null ? 'Nueva suscripción' : 'Editar suscripción'),
        actions: [
          if (old != null)
            IconButton(
              tooltip: 'Eliminar suscripción',
              onPressed: saving ? null : _delete,
              icon: const Icon(Icons.delete_outline),
            ),
        ],
      ),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        TextField(
          controller: name,
          maxLength: 60,
          decoration:
              InputDecoration(labelText: 'Nombre', errorText: nameError),
        ),
        TextField(
          controller: amount,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
              labelText: 'Importe',
              suffixText: currencyIcon,
              errorText: amountError),
        ),
        gap,
        DropdownButtonFormField<String>(
          value: category,
          decoration: const InputDecoration(labelText: 'Categoría'),
          items: [
            for (final entry in categoryLabels.entries)
              DropdownMenuItem(value: entry.key, child: Text(entry.value)),
          ],
          onChanged: (value) => setState(() {
            category = value!;
            if (!iconChosen) icon = categoryIcons[value]!;
          }),
        ),
        gap,
        const Text('Icono'),
        const SizedBox(height: 8),
        Wrap(spacing: 4, runSpacing: 4, children: [
          for (final entry in subscriptionIcons.entries)
            IconButton(
              tooltip: entry.key,
              isSelected: icon == entry.key,
              style: icon == entry.key
                  ? IconButton.styleFrom(
                      backgroundColor:
                          Theme.of(context).colorScheme.primaryContainer)
                  : null,
              onPressed: () => setState(() {
                icon = entry.key;
                iconChosen = true;
              }),
              icon: Icon(entry.value),
            ),
        ]),
        gap,
        SegmentedButton<String>(
          segments: [
            for (final entry in frequencyLabels.entries)
              ButtonSegment(value: entry.key, label: Text(entry.value)),
          ],
          selected: {frequency},
          onSelectionChanged: (value) =>
              setState(() => frequency = value.single),
        ),
        gap,
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.schedule_rounded),
          title: const Text('Próximo cobro'),
          subtitle: Text(DateFormat('MMM d, yyyy').format(next)),
          onTap: _pickDate,
        ),
        if (error != null)
          Text(error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error)),
        gap,
        FilledButton(
          onPressed: saving ? null : _save,
          child: Text(saving ? 'Guardando…' : 'Guardar'),
        ),
      ]),
    );
  }
}
