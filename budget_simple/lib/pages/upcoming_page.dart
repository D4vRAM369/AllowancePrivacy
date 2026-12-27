import 'package:budget_simple/database/tables.dart';
import 'package:budget_simple/struct/database_global.dart';
import 'package:budget_simple/struct/functions.dart';
import 'package:budget_simple/widgets/transaction_entry.dart';
import 'package:flutter/material.dart';

void openUpcoming(BuildContext context) => Navigator.of(context)
    .push(MaterialPageRoute<void>(builder: (_) => const UpcomingPage()));

/// Home line: money already promised within the current allowance.
class CommittedAmount extends StatelessWidget {
  const CommittedAmount({super.key, required this.until});
  final DateTime until;

  @override
  Widget build(BuildContext context) => StreamBuilder<double?>(
        stream: database.totalCommitted(until),
        builder: (context, snapshot) {
          final total = snapshot.data ?? 0;
          if (total <= 0) return const SizedBox.shrink();
          return TextButton.icon(
            onPressed: () => openUpcoming(context),
            icon: const Icon(Icons.event_outlined, size: 18),
            label: Text('${formatAmount(total)} comprometidos este periodo'),
          );
        },
      );
}

/// Entry to "Próximos" on top of the history; hidden when there is nothing.
class UpcomingTile extends StatelessWidget {
  const UpcomingTile({super.key});

  @override
  Widget build(BuildContext context) => StreamBuilder<List<Transaction>>(
        stream: database.watchUpcoming(),
        builder: (context, snapshot) {
          final count = snapshot.data?.length ?? 0;
          if (count == 0) return const SizedBox.shrink();
          return ListTile(
            leading: const Icon(Icons.event_outlined),
            title: const Text('Próximos pagos'),
            subtitle: Text(count == 1 ? '1 programado' : '$count programados'),
            trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 17),
            onTap: () => openUpcoming(context),
          );
        },
      );
}

class UpcomingPage extends StatelessWidget {
  const UpcomingPage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Próximos pagos')),
        body: StreamBuilder<List<Transaction>>(
          stream: database.watchUpcoming(),
          builder: (context, snapshot) {
            final rows = snapshot.data;
            if (rows == null) return const SizedBox.shrink();
            if (rows.isEmpty) {
              return const Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                    'No hay pagos programados. Al añadir un movimiento, toca el reloj y elige una fecha futura.'),
              );
            }
            return ListView(children: [
              for (final row in rows)
                Center(
                    child: TransactionEntry(
                        key: ValueKey(row.id), transaction: row)),
            ]);
          },
        ),
      );
}
