import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:path/path.dart' as p;

import '../../app/app.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_typography.dart';
import '../../core/services/rom_import_service.dart';
import '../emulator/emulator_launch_request.dart';

class ImportsPage extends ConsumerStatefulWidget {
  const ImportsPage({super.key});

  @override
  ConsumerState<ImportsPage> createState() => _ImportsPageState();
}

class _ImportsPageState extends ConsumerState<ImportsPage> {
  bool _isImporting = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Imports')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Import a GBA ROM', style: AppTypography.headline),
                    const SizedBox(height: 8),
                    Text(
                      'Only import ROM files you own and are legally allowed to use. NOSTIXEL does not bundle or distribute copyrighted content.',
                      style: AppTypography.body.copyWith(color: AppColors.gray),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            const _ImportStatusRow(
              label: 'Supported format',
              value: '.gba, .zip',
            ),
            const _ImportStatusRow(label: 'Auto-scan', value: 'Enabled'),
            const _ImportStatusRow(
              label: 'Legal review',
              value: 'User responsibility',
            ),
            const Spacer(),
            FilledButton.icon(
              onPressed: _isImporting ? null : _pickRomFile,
              icon: _isImporting
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.file_upload_rounded),
              label: Text(_isImporting ? 'Importing ROM…' : 'Choose ROM file'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickRomFile() async {
    setState(() => _isImporting = true);
    try {
      final sourcePath = await ref.read(romFilePickerProvider)();
      if (sourcePath == null) return;
      final displayName = p.basename(sourcePath);
      final service = ref.read(romImportServiceProvider);
      final ImportedRomFile imported;
      if (displayName.toLowerCase().endsWith('.zip')) {
        final inspection = await service.inspectZip(sourcePath);
        if (inspection.entries.isEmpty) {
          _showMessage('This ZIP archive does not contain a readable GBA ROM.');
          return;
        }
        final selected = inspection.entries.length == 1
            ? inspection.entries.single
            : await _chooseZipEntry(inspection.entries);
        if (selected == null) return;
        imported = await service.extractZipRom(
          sourcePath: sourcePath,
          archiveSha256: inspection.archiveSha256,
          entryIndex: selected.index,
        );
      } else {
        imported = await service.importGba(sourcePath);
      }

      final game = await ref.read(importedRomRegistrarProvider)(
        imported,
        displayName,
      );
      final romPath = game.romPath;
      final romIdentity = game.saveIdentity;
      if (romPath == null || romIdentity == null) {
        throw StateError('The imported ROM was not saved to the library.');
      }
      ref.invalidate(libraryProvider);
      if (mounted) {
        context.go(
          '/emulator',
          extra: EmulatorLaunchRequest(
            romPath: romPath,
            romIdentity: romIdentity,
            title: game.title,
          ),
        );
      }
    } on RomImportException catch (error) {
      _showMessage(error.message);
    } catch (error) {
      _showMessage('Could not import the selected ROM: $error');
    } finally {
      if (mounted) setState(() => _isImporting = false);
    }
  }

  Future<ZipRomEntry?> _chooseZipEntry(List<ZipRomEntry> entries) {
    return showDialog<ZipRomEntry>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Choose a GBA ROM'),
        children: [
          for (final entry in entries)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, entry),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(entry.name),
                    const SizedBox(height: 4),
                    Text(
                      _formatSize(entry.sizeBytes),
                      style: AppTypography.caption.copyWith(
                        color: AppColors.gray,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
  }

  String _formatSize(int sizeBytes) {
    if (sizeBytes < 1024 * 1024) {
      return '${(sizeBytes / 1024).toStringAsFixed(0)} KB';
    }
    return '${(sizeBytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }
}

class _ImportStatusRow extends StatelessWidget {
  const _ImportStatusRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: AppTypography.body.copyWith(color: AppColors.gray),
          ),
          Text(
            value,
            style: AppTypography.body.copyWith(color: AppColors.white),
          ),
        ],
      ),
    );
  }
}
