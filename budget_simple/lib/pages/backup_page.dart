import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:budget_simple/backup/backup_crypto.dart';
import 'package:budget_simple/backup/backup_service.dart';
import 'package:budget_simple/backup/csv_zip.dart';
import 'package:budget_simple/backup/data_transfer.dart';
import 'package:budget_simple/pages/backup_password_page.dart';
import 'package:budget_simple/struct/database_global.dart';
import 'package:budget_simple/struct/languages_dict.dart';

class BackupPage extends StatefulWidget {
  const BackupPage({super.key});
  @override
  State<BackupPage> createState() => _BackupPageState();
}

class _BackupPageState extends State<BackupPage> {
  late final service = BackupService(database, sharedPreferences);
  Map<String, dynamic> status = {};
  bool busy = false;
  bool encrypt = true;
  int hours = 24;
  int retention = 7;
  String? message;

  @override
  void initState() {
    super.initState();
    _run(_refresh);
  }

  Future<void> _refresh() async {
    final value = await service.platform.status();
    if (!mounted) return;
    setState(() {
      status = value;
      hours = (value['intervalHours'] as num?)?.toInt() ?? 24;
      retention = (value['retention'] as num?)?.toInt() ?? 7;
    });
  }

  Future<void> _run(Future<void> Function() action) async {
    if (busy) return;
    setState(() {
      busy = true;
      message = null;
    });
    try {
      await action();
    } on PlatformException {
      if (mounted) {
        setState(() => message =
            'No se pudo acceder al archivo, carpeta o clave. Revisa los permisos y el espacio disponible.');
      }
    } catch (_) {
      // Never display parser exceptions: they can include financial contents.
      if (mounted) {
        setState(() => message =
            'No se completó la operación. Comprueba formato, contraseña y espacio. Los datos existentes se conservan si la importación falla.');
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  void _success(String value) {
    if (mounted) setState(() => message = value);
  }

  Future<bool> _confirm(String title, String description) async {
    if (!mounted) return false;
    return await showDialog<bool>(
            context: context,
            builder: (context) => AlertDialog(
                    title: Text(title),
                    content: SingleChildScrollView(child: Text(description)),
                    actions: [
                      TextButton(
                          onPressed: () => Navigator.pop(context, false),
                          child: const Text('Cancelar')),
                      FilledButton(
                          onPressed: () => Navigator.pop(context, true),
                          child: const Text('Confirmar'))
                    ])) ??
        false;
  }

  /// Opens the password panel when there is none yet. False if still missing.
  Future<bool> _ensureVault() async {
    if (service.vaultHeader == null) await _openPasswordPanel();
    return service.vaultHeader != null;
  }

  Future<void> _openPasswordPanel() async {
    if (!mounted) return;
    await Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) => BackupPasswordPage(service: service)));
    if (mounted) setState(() {});
  }

  /// [title] and [description] say what is being opened or protected;
  /// [validate] returns the problem with the typed value, if any.
  Future<String?> _password(
      {required String title,
      required String description,
      String label = 'Contraseña',
      bool hidden = true,
      String? Function(String)? validate}) async {
    if (!mounted) return null;
    final controller = TextEditingController();
    String? error;
    try {
      return await showDialog<String>(
          context: context,
          barrierDismissible: false,
          builder: (context) => StatefulBuilder(
              builder: (context, update) => AlertDialog(
                  title: Text(title),
                  content: SingleChildScrollView(
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Text(description),
                    TextField(
                        controller: controller,
                        obscureText: hidden,
                        autocorrect: false,
                        enableSuggestions: false,
                        maxLength: 1024,
                        decoration: InputDecoration(
                            labelText: label,
                            errorText: error,
                            errorMaxLines: 3,
                            counterText: '')),
                  ])),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Cancelar')),
                    FilledButton(
                        onPressed: () {
                          final value = controller.text;
                          if (value.isEmpty) return;
                          final problem = validate?.call(value);
                          if (problem != null) {
                            update(() => error = problem);
                            return;
                          }
                          Navigator.pop(context, value);
                        },
                        child: const Text('Continuar')),
                  ])));
    } finally {
      // Let the dismissed route release its TextField before disposing.
      Future<void>.delayed(
          const Duration(milliseconds: 500), controller.dispose);
    }
  }

  String _name(String extension) =>
      'allowance-privacy-${DateTime.now().toUtc().toIso8601String().replaceAll(':', '-')}$extension';

  Future<void> _exportCsv() async {
    if (!await _confirm('CSV sin cifrar',
        'El archivo contiene movimientos legibles por cualquiera que tenga acceso. No incluye presupuesto, suscripciones, notas de voz ni ajustes.')) {
      return;
    }
    final rows = (await service.snapshot()).transactions;
    final bytes = Uint8List.fromList(utf8.encode(TransactionCsv.encode(rows)));
    if (await service.platform
        .writeDocument(_name('.csv'), 'text/csv', bytes)) {
      _success('CSV exportado: ${rows.length} movimientos.');
    }
  }

  Future<void> _exportCsvZip() async {
    // Shown while typing: there is no second field, and a typo is final.
    final password = await _password(
        title: 'CSV en ZIP cifrado',
        description:
            'Se abre con 7-Zip o WinZip. El cifrado ZIP resiste peor los intentos de adivinar la contraseña que tus copias: usa una larga y DISTINTA de la de tus copias. Sin ella no se puede recuperar.',
        hidden: false,
        validate: (value) => CsvZip.validPassword(value)
            ? null
            : 'Entre 12 y 128 caracteres, sin tildes, eñes ni emojis (no todos los programas los admiten).');
    if (password == null) return;
    final rows = (await service.snapshot()).transactions;
    final bytes = await CsvZip.encode(TransactionCsv.encode(rows), password);
    if (await service.platform
        .writeDocument(_name('.zip'), 'application/zip', bytes)) {
      _success('ZIP cifrado exportado: ${rows.length} movimientos.');
    }
  }

  Future<void> _importCsv() async {
    final bytes = await service.platform.readDocument();
    if (bytes == null) return;
    final String csv;
    if (CsvZip.isZip(bytes)) {
      final password = await _password(
          title: 'Abrir ZIP cifrado',
          description:
              'Introduce la contraseña del ZIP. Solo se admiten los creados por esta app.');
      if (password == null) return;
      csv = await CsvZip.decode(bytes, password);
    } else {
      csv = utf8.decode(bytes);
    }
    final rows = TransactionCsv.decode(csv);
    final preview = rows
        .take(3)
        .map((row) => '${row.date.toLocal()} · ${row.name} · ${row.amount}')
        .join('\n');
    if (!await _confirm('Importar ${rows.length} movimientos',
        '$preview\n\nSe añadirán los movimientos sin modificar el presupuesto. Se omiten coincidencias exactas de fecha, concepto e importe.')) {
      return;
    }
    final count = await DataTransfer(database).importCsv(rows);
    _success(
        'Importados $count movimientos; ${rows.length - count} duplicados omitidos.');
  }

  Future<void> _exportBackup() async {
    if (encrypt) {
      if (!await _ensureVault()) return;
    } else {
      if (!await _confirm('Backup sin cifrar',
          'Esta copia contiene presupuesto, movimientos, suscripciones y ajustes de moneda, idioma, tema y vibración en texto legible. '
              'Las notas de voz NO se incluyen: solo viajan en copias cifradas.')) {
        return;
      }
    }
    final bytes = await service.createBackup(encrypted: encrypt);
    if (await service.platform
        .writeDocument(_name('.apbackup'), 'application/octet-stream', bytes)) {
      _success(
          'Copia completa guardada${encrypt ? ' con contraseña' : ' sin cifrar'}.'
          '${service.omittedVoices > 0 ? ' ATENCIÓN: ${service.omittedVoices} notas de voz no se pudieron leer y no están en la copia.' : ''}');
    }
  }

  Future<void> _restore() async {
    final bytes = await service.platform.readDocument();
    if (bytes == null) return;
    String? password;
    final encrypted = BackupCrypto.isEncrypted(bytes);
    if (encrypted) {
      final hint = BackupCrypto.hintOf(bytes);
      password = await _password(
          title: 'Abrir copia cifrada',
          description:
              'Introduce la contraseña de la copia o su código de recuperación.'
              '${hint.isEmpty ? '' : '\n\nPista: $hint'}',
          label: 'Contraseña o código');
      if (password == null) return;
    }
    final data = await service.parseBackup(bytes, password: password);
    if (!await _confirm(
        'Restaurar copia completa',
        '${encrypted ? 'Copia cifrada y autenticada.' : 'Copia SIN cifrar: su autenticidad no está protegida.'}\n'
        '${data.transactions.length} movimientos (${data.transactions.where((row) => row.voice != null).length} con nota de voz), ${data.subscriptions.length} suscripciones. Presupuesto: ${data.budget.amount}.\n'
            'Sustituirá todos los movimientos, notas de voz, suscripciones y el presupuesto actuales, además de los ajustes incluidos. '
            'Exporta primero una copia de tus datos actuales si deseas conservarlos.')) {
      return;
    }
    await service.restore(data);
    currencyIcon = sharedPreferences.getString('currencyIcon') ?? '\$';
    language = sharedPreferences.getString('language') ??
        (getDeviceLanguage() ?? 'en');
    themeMode = sharedPreferences.getString('themeMode') ?? 'System';
    _success(
        'Copia restaurada. Los ajustes de apariencia se aplicarán completamente al volver a abrir la app.');
  }

  Future<void> _configure() async {
    if (status['folderSelected'] != true &&
        !await service.platform.pickFolder()) return;
    if (!await _ensureVault()) {
      await _refresh();
      return;
    }
    await service.configureAutomatic(hours: hours, retention: retention);
    await _refresh();
    _success(
        'AutoBackup activado y cifrado. Android puede aplazar las copias para ahorrar batería.');
  }

  @override
  Widget build(BuildContext context) {
    final enabled = status['enabled'] == true;
    final last = status['lastSuccess'];
    return PopScope(
        canPop: !busy,
        child: Scaffold(
            appBar: AppBar(title: const Text('Copias y datos')),
            body: ListView(padding: const EdgeInsets.all(16), children: [
              if (busy)
                const LinearProgressIndicator(
                    semanticsLabel: 'Operación en curso'),
              if (message != null)
                Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Text(message!, semanticsLabel: message)),
              const Text('CSV · intercambio',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              const Text(
                  'Formato: date,name,amount. Fechas ISO 8601 UTC y punto decimal. Solo movimientos, sin notas de voz.'),
              ListTile(
                  leading: const Icon(Icons.file_upload_outlined),
                  title: const Text('Exportar CSV sin cifrar'),
                  onTap: busy ? null : () => _run(_exportCsv)),
              ListTile(
                  leading: const Icon(Icons.folder_zip_outlined),
                  title: const Text('Exportar CSV en ZIP cifrado'),
                  subtitle: const Text('AES-256 · compatible con 7-Zip'),
                  onTap: busy ? null : () => _run(_exportCsvZip)),
              ListTile(
                  leading: const Icon(Icons.file_download_outlined),
                  title: const Text('Importar CSV o ZIP'),
                  onTap: busy ? null : () => _run(_importCsv)),
              const Divider(),
              const Text('Backup completo',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              const Text(
                  'Presupuesto, movimientos, suscripciones y ajustes admitidos. Las notas de voz solo se incluyen si cifras la copia. No incluye PIN, credenciales ni configuración de AutoBackup.'),
              SwitchListTile(
                  title: const Text('Cifrar con contraseña'),
                  value: encrypt,
                  subtitle: const Text('AES-256-GCM · Argon2id'),
                  onChanged:
                      busy ? null : (value) => setState(() => encrypt = value)),
              ListTile(
                  leading: const Icon(Icons.key_outlined),
                  title: const Text('Contraseña y código de recuperación'),
                  subtitle: Text(service.vaultHeader == null
                      ? 'Sin configurar'
                      : 'Configurados · también para AutoBackup'),
                  trailing:
                      const Icon(Icons.arrow_forward_ios_rounded, size: 17),
                  onTap: busy ? null : _openPasswordPanel),
              ListTile(
                  leading: const Icon(Icons.save_outlined),
                  title: const Text('Crear backup'),
                  onTap: busy ? null : () => _run(_exportBackup)),
              ListTile(
                  leading: const Icon(Icons.restore),
                  title: const Text('Restaurar backup'),
                  onTap: busy ? null : () => _run(_restore)),
              const Divider(),
              const Text('AutoBackup cifrado',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              const Text(
                  'Carpeta elegida por ti, sin nube integrada. Las copias pueden sobrevivir a la desinstalación: guarda su contraseña. Requiere Android 6 o posterior.'),
              ListTile(
                  leading: const Icon(Icons.folder_outlined),
                  title: Text(status['folderSelected'] == true
                      ? 'Carpeta seleccionada · cambiar'
                      : 'Elegir carpeta'),
                  onTap: busy
                      ? null
                      : () => _run(() async {
                            await service.platform.pickFolder();
                            await _refresh();
                          })),
              DropdownButtonFormField<int>(
                  value: hours,
                  decoration: const InputDecoration(labelText: 'Frecuencia'),
                  items: const [
                    DropdownMenuItem(value: 24, child: Text('Diaria')),
                    DropdownMenuItem(value: 168, child: Text('Semanal'))
                  ],
                  onChanged: busy || enabled
                      ? null
                      : (v) => setState(() => hours = v!)),
              DropdownButtonFormField<int>(
                  value: retention,
                  decoration:
                      const InputDecoration(labelText: 'Copias a conservar'),
                  items: [3, 7, 14]
                      .map((n) =>
                          DropdownMenuItem(value: n, child: Text('$n copias')))
                      .toList(),
                  onChanged: busy || enabled
                      ? null
                      : (v) => setState(() => retention = v!)),
              SwitchListTile(
                  title: const Text('Activar AutoBackup'),
                  value: enabled,
                  subtitle: const Text(
                      'Para cambiar la frecuencia, desactiva y configura de nuevo.'),
                  onChanged: busy
                      ? null
                      : (value) => _run(() async {
                            if (value) {
                              await _configure();
                            } else {
                              await service.platform.disable();
                              await _refresh();
                            }
                          })),
              if (enabled)
                ListTile(
                    leading: const Icon(Icons.backup_outlined),
                    title: const Text('Crear copia automática ahora'),
                    onTap: busy
                        ? null
                        : () => _run(() async {
                              await service.runAutomatic();
                              await _refresh();
                              _success('Copia cifrada verificada y guardada.');
                            })),
              Text(last is num && last > 0
                  ? 'Última copia: ${DateTime.fromMillisecondsSinceEpoch(last.toInt()).toLocal()}'
                  : 'Todavía no hay copias automáticas correctas.'),
              if ((sharedPreferences.getInt(BackupService.omittedVoicesKey) ?? 0) >
                  0)
                const Text(
                    'La última copia automática no pudo leer algunas notas de voz y no las incluye.'),
              if (status['lastError'] != null)
                const Text(
                    'La última copia automática falló. Comprueba la carpeta y vuelve a intentarlo.'),
              const SizedBox(height: 24),
            ])));
  }
}
