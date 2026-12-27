import 'package:budget_simple/backup/backup_crypto.dart';
import 'package:budget_simple/backup/backup_service.dart';
import 'package:flutter/material.dart';

/// Sets the password, hint and recovery code used by every encrypted copy.
class BackupPasswordPage extends StatefulWidget {
  const BackupPasswordPage({super.key, required this.service});
  final BackupService service;

  @override
  State<BackupPasswordPage> createState() => _BackupPasswordPageState();
}

class _BackupPasswordPageState extends State<BackupPasswordPage> {
  final password = TextEditingController();
  final repeated = TextEditingController();
  final hint = TextEditingController();
  late bool editing = widget.service.vaultHeader == null;
  bool visible = false;
  bool busy = false;
  bool written = false;
  String? error;

  /// Created but not active until the user confirms having saved the code.
  BackupVault? pending;

  @override
  void dispose() {
    password.dispose();
    repeated.dispose();
    hint.dispose();
    super.dispose();
  }

  Future<void> _generate() async {
    final value = password.text;
    final clue = hint.text.trim();
    final problem = value.runes.length < 12
        ? 'La contraseña necesita al menos 12 caracteres.'
        : value != repeated.text
            ? 'Las contraseñas no coinciden.'
            : !BackupCrypto.validHint(clue, value)
                ? 'La pista no puede contener la contraseña.'
                : null;
    setState(() {
      error = problem;
      busy = problem == null;
    });
    if (problem != null) return;
    try {
      final vault = await BackupCrypto.createVault(value, hint: clue);
      if (!mounted) return;
      setState(() {
        pending = vault;
        written = false;
      });
    } catch (_) {
      if (mounted) setState(() => error = 'No se pudo generar el código.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _activate() async {
    setState(() => busy = true);
    try {
      await widget.service.saveVault(pending!);
      if (!mounted) return;
      setState(() => busy = false);
      Navigator.pop(context);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        busy = false;
        error = 'No se pudo guardar. La configuración anterior sigue activa.';
      });
    }
  }

  List<Widget> _summary() {
    final clue = BackupCrypto.vaultHint(widget.service.vaultHeader!);
    return [
      const ListTile(
        contentPadding: EdgeInsets.zero,
        leading: Icon(Icons.verified_user_outlined),
        title: Text('Contraseña y código activos'),
        subtitle: Text('Se usan en las copias manuales y en AutoBackup.'),
      ),
      ListTile(
        contentPadding: EdgeInsets.zero,
        leading: const Icon(Icons.lightbulb_outline),
        title: const Text('Pista'),
        subtitle: Text(clue.isEmpty ? 'Sin pista' : clue),
      ),
      const SizedBox(height: 12),
      const Text(
          'Por seguridad, ni la contraseña ni el código se pueden volver a mostrar. Si has perdido alguno, crea unos nuevos: las copias anteriores seguirán abriéndose con los suyos.'),
      const SizedBox(height: 20),
      FilledButton.icon(
        onPressed: () => setState(() => editing = true),
        icon: const Icon(Icons.key_outlined),
        label: const Text('Cambiar contraseña y código'),
      ),
    ];
  }

  Widget _secret(TextEditingController controller, String label) => TextField(
        controller: controller,
        obscureText: !visible,
        autocorrect: false,
        enableSuggestions: false,
        maxLength: 1024,
        decoration: InputDecoration(
          labelText: label,
          counterText: '',
          suffixIcon: IconButton(
            tooltip: visible ? 'Ocultar contraseña' : 'Mostrar contraseña',
            icon: Icon(visible
                ? Icons.visibility_off_outlined
                : Icons.visibility_outlined),
            onPressed: () => setState(() => visible = !visible),
          ),
        ),
      );

  List<Widget> _form() => [
        const Text(
            'Protege tus copias cifradas. Usa al menos 12 caracteres; varias palabras al azar funcionan muy bien.'),
        const SizedBox(height: 12),
        _secret(password, 'Contraseña'),
        const SizedBox(height: 12),
        _secret(repeated, 'Repetir contraseña'),
        const SizedBox(height: 12),
        TextField(
          controller: hint,
          maxLength: BackupCrypto.maxHint,
          decoration: const InputDecoration(
            labelText: 'Pista (opcional)',
            helperText:
                'Va SIN cifrar dentro del archivo: cualquiera que lo tenga puede leerla.',
            helperMaxLines: 2,
          ),
        ),
        const SizedBox(height: 20),
        FilledButton(
          onPressed: busy ? null : _generate,
          child: Text(busy ? 'Generando…' : 'Continuar'),
        ),
      ];

  List<Widget> _code() => [
        const Text('Tu código de recuperación',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        const Text(
            'Si olvidas la contraseña, este código junto con el archivo de la copia recupera tus datos. Solo se muestra ahora.'),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.secondaryContainer,
            borderRadius: BorderRadius.circular(16),
          ),
          child: SelectableText(
            pending!.code,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'monospace',
              fontSize: 20,
              height: 1.5,
              color: Theme.of(context).colorScheme.onSecondaryContainer,
            ),
          ),
        ),
        const SizedBox(height: 12),
        const Text(
            'Guárdalo en papel o en un gestor de contraseñas, nunca junto a las copias: quien tenga ambas cosas puede leerlas.'),
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          value: written,
          onChanged: busy ? null : (value) => setState(() => written = value!),
          title: const Text('Lo he guardado en un lugar seguro'),
        ),
        const SizedBox(height: 12),
        FilledButton(
          onPressed: written && !busy ? _activate : null,
          child: const Text('Activar'),
        ),
      ];

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: !busy,
        child: Scaffold(
          appBar: AppBar(title: const Text('Contraseña de copias')),
          body: ListView(padding: const EdgeInsets.all(16), children: [
            if (busy) const LinearProgressIndicator(),
            ...pending != null
                ? _code()
                : editing
                    ? _form()
                    : _summary(),
            if (error != null)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(error!,
                    style:
                        TextStyle(color: Theme.of(context).colorScheme.error)),
              ),
          ]),
        ),
      );
}
