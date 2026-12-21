import 'dart:typed_data';

import 'package:budget_bites/core/constants/app_constants.dart';
import 'package:budget_bites/core/utils/formatters.dart';
import 'package:budget_bites/features/scanning/models/scan_candidate.dart';
import 'package:budget_bites/features/scanning/services/photo_scan_service.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

class PhotoScanSheet extends StatefulWidget {
  const PhotoScanSheet({
    required this.candidates,
    required this.title,
    required this.confirmLabel,
    this.askExpiry = false,
    this.service = const PhotoScanService(),
    super.key,
  });

  final List<ScanCandidate> candidates;
  final String title;
  final String confirmLabel;
  final bool askExpiry;
  final PhotoScanService service;

  static Future<ScanResult?> show(
    BuildContext context, {
    required List<ScanCandidate> candidates,
    required String title,
    required String confirmLabel,
    bool askExpiry = false,
  }) => showModalBottomSheet<ScanResult>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    builder: (_) => PhotoScanSheet(
      candidates: candidates,
      title: title,
      confirmLabel: confirmLabel,
      askExpiry: askExpiry,
    ),
  );

  @override
  State<PhotoScanSheet> createState() => _PhotoScanSheetState();
}

class _PhotoScanSheetState extends State<PhotoScanSheet> {
  final _search = TextEditingController();
  final _quantity = TextEditingController();
  Uint8List? _photo;
  List<String> _labels = const [];
  ScanCandidate? _candidate;
  DateTime? _expiry;
  String? _message;
  bool _busy = false;

  double? get _amount => double.tryParse(_quantity.text.replaceAll(',', '.'));

  @override
  void dispose() {
    _search.dispose();
    _quantity.dispose();
    super.dispose();
  }

  Future<void> _capture(ImageSource source) async {
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      final picked = await widget.service.takePhoto(source);
      if (picked == null || !mounted) return;
      final bytes = await picked.readAsBytes();
      if (!mounted) return;
      setState(() {
        _photo = bytes;
        _candidate = null;
        _labels = const [];
        _expiry = null;
        _search.clear();
      });
      final labels = await widget.service.recognize(picked);
      if (!mounted) return;
      setState(() {
        _labels = labels;
        if (!widget.service.supported) {
          _message = 'Pengenalan foto tersedia di Android dan iOS. Pilih item secara manual';
        } else if (matchScanLabels(widget.candidates, labels).isEmpty) {
          _message =
              'Belum ada kecocokan yang jelas. Cari dan konfirmasi item';
        }
      });
    } on Object catch (_) {
      if (mounted) {
        setState(
          () => _message = 'Foto tidak dapat dipindai. Coba lagi atau pilih item secara manual',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _select(ScanCandidate candidate) {
    final today = DateTime.now();
    setState(() {
      _candidate = candidate;
      _quantity.text = candidate.quantity.toString();
      _expiry = candidate.expiryDays == null
          ? null
          : DateTime(
              today.year,
              today.month,
              today.day + candidate.expiryDays!,
            );
      _search.clear();
    });
  }

  Future<void> _pickExpiry() async {
    final today = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: _expiry ?? today,
      firstDate: DateTime(today.year - 2),
      lastDate: DateTime(today.year + 5),
    );
    if (mounted && date != null) setState(() => _expiry = date);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    final amount = _amount;
    final candidate = _candidate;
    final isMeal = candidate?.unit == 'porsi';
    final isDrink = candidate?.id.startsWith('drink_') ?? false;
    final validAmount =
        amount != null &&
        amount.isFinite &&
        amount > 0 &&
        (isMeal
            ? amount >= 0.25 && amount <= 10
            : isDrink
            ? amount >= 1 && amount <= 5000 && amount == amount.roundToDouble()
            : amount <= 100000);
    final matches = matchScanLabels(widget.candidates, _labels);
    final query = _search.text.trim().toLowerCase();
    final results = query.isEmpty
        ? matches
        : widget.candidates
              .where(
                (candidate) => candidate.name.toLowerCase().contains(query),
              )
              .toList();
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        20,
        0,
        20,
        24 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          Text(widget.title, style: theme.textTheme.headlineSmall),
          const Text(
            'Ambil foto satu item, lalu konfirmasi hasil dan jumlahnya',
          ),
          if (_photo != null)
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.memory(_photo!, height: 150, fit: BoxFit.cover),
            ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                onPressed: _busy ? null : () => _capture(ImageSource.camera),
                icon: const Icon(Icons.photo_camera_outlined),
                label: const Text('Ambil foto'),
              ),
              OutlinedButton.icon(
                onPressed: _busy ? null : () => _capture(ImageSource.gallery),
                icon: const Icon(Icons.photo_library_outlined),
                label: const Text('Pilih foto'),
              ),
            ],
          ),
          if (_busy) const LinearProgressIndicator(),
          if (_labels.isNotEmpty)
            Text(
              'Label terdeteksi: ${_labels.join(', ')}',
              style: theme.textTheme.bodySmall,
            ),
          if (_message != null)
            Text(_message!, style: theme.textTheme.bodySmall),
          const SizedBox(height: AppConstants.spaceSm),
          TextField(
            controller: _search,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelStyle: WidgetStateTextStyle.resolveWith(
                (states) => TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w400,
                  color: states.contains(WidgetState.error)
                      ? c.error
                      : states.contains(WidgetState.focused)
                      ? c.onSurfaceVariant.withAlpha(180)
                      : c.onSurfaceVariant,
                ),
              ),
              labelText: 'Cari item di katalog',
              prefixIcon: const Icon(Icons.search),
            ),
          ),
          if (results.isNotEmpty) ...[
            Text(
              query.isEmpty ? 'Saran dari foto' : 'Hasil pencarian',
              style: theme.textTheme.titleSmall,
            ),
            for (final item in results.take(12))
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(item.name),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _select(item),
              ),
          ],
          if (candidate != null) ...[
            Text(candidate.name, style: theme.textTheme.titleLarge),
            TextField(
              controller: _quantity,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                labelStyle: WidgetStateTextStyle.resolveWith(
                  (states) => TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w400,
                    color: states.contains(WidgetState.error)
                        ? c.error
                        : states.contains(WidgetState.focused)
                        ? c.onSurfaceVariant.withAlpha(180)
                        : c.onSurfaceVariant,
                  ),
                ),
                labelText: 'Jumlah (${candidate.unit})',
                errorText: validAmount ? null : 'Masukkan jumlah yang valid',
              ),
            ),
            if (validAmount && candidate.nutrition != null)
              Text('Perkiraan gizi: \n${candidate.nutrition!.describe(amount)}')
            else
              const Text('Informasi gizi belum tersedia'),
            if (widget.askExpiry) ...[
              OutlinedButton.icon(
                onPressed: _pickExpiry,
                icon: const Icon(Icons.calendar_month_outlined),
                label: Text(
                  _expiry == null
                      ? 'Pilih tanggal kadaluarsa'
                      : 'Perkiraan kadaluarsa: ${shortIndonesianDate(_expiry!)}',
                ),
              ),
            ] else if (candidate.expiryDays != null)
              Text(
                'Saran periksa stok: ${candidate.expiryDays} hari. Sesuaikan dengan label dan kondisi penyimpanan',
              ),
            const SizedBox(height: AppConstants.spaceSm),
          ],
          FilledButton(
            onPressed:
                !_busy &&
                    candidate != null &&
                    validAmount &&
                    (!widget.askExpiry || _expiry != null)
                ? () => Navigator.pop(context, (
                    candidate: candidate,
                    quantity: amount,
                    expiry: _expiry,
                  ))
                : null,
            child: Text(widget.confirmLabel),
          ),
        ],
      ),
    );
  }
}
