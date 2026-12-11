import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../models/transmission.dart';
import '../services/auth_service.dart';
import '../services/transmission_service.dart';
import 'widgets/return_loan_dialog.dart';
import 'widgets/receipt_download_button.dart';
import 'widgets/history_filters.dart';
import 'widgets/privacy_notice.dart';

class CahierPage extends StatefulWidget {
  final AuthService auth;

  const CahierPage({
    super.key,
    required this.auth,
  });

  @override
  State<CahierPage> createState() => _CahierPageState();
}

class _CahierPageState extends State<CahierPage> {
  final _searchController = TextEditingController();
  final Set<String> _returningIds = <String>{};
  final Set<String> _switchingTypeIds = <String>{};
  final Set<String> _deletingIds = <String>{};
  late final TransmissionService _service;
  late Future<List<Transmission>> _future;
  HistoryCategory _category = HistoryCategory.all;
  int? _year;

  bool get _hasFilters => _searchController.text.trim().isNotEmpty ||
      _category != HistoryCategory.all || _year != null;

  @override
  void initState() {
    super.initState();
    _service = TransmissionService(auth: widget.auth);
    _load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _load() {
    // Charge l'historique complet pour permettre les filtres par année.
    _future = _service.getTransmissions();
  }

  void _onSearchChanged(String value) => setState(() {});

  Future<void> _refresh() async {
    setState(_load);
    await _future;
  }

  void _clearSearch() {
    _searchController.clear();
    setState(() {});
  }

  Future<void> _markReturned(Transmission transmission) async {
    final returnComment = await showReturnLoanDialog(
      context,
      transmission.equipmentLabel,
    );
    if (returnComment == null || !mounted) return;

    setState(() {
      _returningIds.add(transmission.id);
    });

    try {
      await _service.markLoanReturned(
        transmission.id,
        returnComment: returnComment,
      );
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Prêt marqué comme rendu.')),
      );
      setState(_load);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    } finally {
      if (mounted) {
        setState(() {
          _returningIds.remove(transmission.id);
        });
      }
    }
  }

  Future<void> _switchType(Transmission transmission) async {
    final targetType = transmission.type == TransmissionType.don
        ? TransmissionType.pret
        : TransmissionType.don;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          targetType == TransmissionType.pret
              ? 'Convertir en prêt ?'
              : 'Convertir en don ?',
        ),
        content: Text(
          targetType == TransmissionType.pret
              ? 'Cette transmission sera enregistrée comme un prêt en cours.'
              : 'Cette transmission sera enregistrée comme un don définitivement conservé par le bénéficiaire.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Convertir'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() {
      _switchingTypeIds.add(transmission.id);
    });

    try {
      await _service.switchTransmissionType(transmission.id, targetType);
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            targetType == TransmissionType.pret
                ? 'Transmission convertie en prêt.'
                : 'Transmission convertie en don.',
          ),
        ),
      );
      setState(_load);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    } finally {
      if (mounted) {
        setState(() {
          _switchingTypeIds.remove(transmission.id);
        });
      }
    }
  }

  Future<void> _deleteTransmission(Transmission transmission) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Supprimer la transmission ?'),
        content: Text(
          'Voulez-vous vraiment supprimer définitivement la transmission '
          '« ${transmission.equipmentLabel} » destinée à ${transmission.beneficiary} ?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Colors.red,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() {
      _deletingIds.add(transmission.id);
    });

    try {
      await _service.deleteTransmission(transmission.id);
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Transmission supprimée.')),
      );
      setState(_load);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    } finally {
      if (mounted) {
        setState(() {
          _deletingIds.remove(transmission.id);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6FBFC),
      appBar: AppBar(
        title: const Text('Consulter le cahier'),
        backgroundColor: Colors.white,
        actions: [
          IconButton(
            tooltip: 'Protection des données personnelles',
            icon: const Icon(Icons.privacy_tip_outlined),
            onPressed: () => PrivacyNotice.show(context),
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: _searchController,
                  onChanged: _onSearchChanged,
                  decoration: InputDecoration(
                    hintText: 'Rechercher dans tout l’historique…',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _searchController.text.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Effacer la recherche',
                            onPressed: _clearSearch,
                            icon: const Icon(Icons.close),
                          ),
                    filled: true,
                    fillColor: const Color(0xFFF6FBFC),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: const BorderSide(color: Color(0xFFE0F1F3)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: const BorderSide(color: Color(0xFFE0F1F3)),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                FutureBuilder<List<Transmission>>(
                  future: _future,
                  builder: (context, snapshot) => HistoryFilters(
                    category: _category,
                    year: _year,
                    years: historyYears(snapshot.data ?? const []),
                    onCategoryChanged: (value) => setState(() => _category = value),
                    onYearChanged: (value) => setState(() => _year = value),
                    onReset: () => setState(() {
                      _category = HistoryCategory.all;
                      _year = null;
                    }),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  _hasFilters ? 'Résultats filtrés' : 'Historique complet',
                  style: const TextStyle(
                    color: Color(0xFF62818A),
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: FutureBuilder<List<Transmission>>(
              future: _future,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError) {
                  return _ErrorState(
                    message: snapshot.error.toString(),
                    onRetry: () => setState(_load),
                  );
                }

                final transmissions = filterHistory(
                  snapshot.data ?? const [],
                  category: _category,
                  year: _year,
                  query: _searchController.text,
                );

                if (transmissions.isEmpty) {
                  return RefreshIndicator(
                    onRefresh: _refresh,
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: [
                        const SizedBox(height: 150),
                        const Icon(
                          Icons.menu_book_outlined,
                          size: 56,
                          color: Color(0xFF8AA5AB),
                        ),
                        const SizedBox(height: 16),
                        Center(
                          child: Text(
                            _hasFilters
                                ? 'Aucun résultat pour ces filtres ou cette recherche.'
                                : 'Aucune opération enregistrée.',
                            style: const TextStyle(
                              color: Color(0xFF62818A),
                              fontSize: 16,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }

                return RefreshIndicator(
                  onRefresh: _refresh,
                  child: ListView.separated(
                    padding: const EdgeInsets.all(20),
                    itemCount: transmissions.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final transmission = transmissions[index];

                      return TransmissionCard(
                        transmission: transmission,
                        signatureLoader: _service.getSignature,
                        receiptService: _service,
                        markingReturned:
                            _returningIds.contains(transmission.id),
                        onMarkReturned: transmission.isActiveLoan
                            ? () => _markReturned(transmission)
                            : null,
                        switchingType:
                            _switchingTypeIds.contains(transmission.id),
                        onSwitchType: () => _switchType(transmission),
                        deleting: _deletingIds.contains(transmission.id),
                        onDelete: () => _deleteTransmission(transmission),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class TransmissionCard extends StatelessWidget {
  final Transmission transmission;
  final VoidCallback? onMarkReturned;
  final bool markingReturned;
  final VoidCallback? onSwitchType;
  final bool switchingType;
  final VoidCallback? onDelete;
  final bool deleting;
  final Future<Uint8List> Function(String id)? signatureLoader;
  final TransmissionService? receiptService;

  const TransmissionCard({
    super.key,
    required this.transmission,
    this.onMarkReturned,
    this.markingReturned = false,
    this.onSwitchType,
    this.switchingType = false,
    this.onDelete,
    this.deleting = false,
    this.signatureLoader,
    this.receiptService,
  });

  String _date(DateTime date) {
    final local = date.toLocal();
    final day = local.day.toString().padLeft(2, '0');
    final month = local.month.toString().padLeft(2, '0');
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');
    return '$day/$month/${local.year} à $hour:$minute';
  }

  @override
  Widget build(BuildContext context) {
    final isDonation = transmission.type == TransmissionType.don;
    final accent = isDonation
        ? const Color(0xFF2D9595)
        : const Color(0xFF5EA0D9);

    return Card(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: Color(0xFFE2EEF0)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      _TypeChip(
                        label: transmission.type.label,
                        color: accent,
                      ),
                      if (transmission.type == TransmissionType.pret)
                        _LoanStatusChip(status: transmission.loanStatus),
                      Text(
                        transmission.equipmentLabel,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF214B55),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (receiptService != null)
                      ReceiptDownloadButton(
                        transmission: transmission,
                        service: receiptService!,
                      ),
                    if (onSwitchType != null) ...[
                      const SizedBox(width: 4),
                      IconButton(
                        tooltip: isDonation ? 'Changer en prêt' : 'Changer en don',
                        onPressed: switchingType ? null : onSwitchType,
                        icon: switchingType
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.swap_horiz_outlined, size: 20),
                        color: const Color(0xFF214B55),
                      ),
                    ],
                    if (onDelete != null) ...[
                      const SizedBox(width: 2),
                      IconButton(
                        tooltip: 'Supprimer',
                        onPressed: deleting ? null : onDelete,
                        icon: deleting
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Color(0xFFD32F2F),
                                ),
                              )
                            : const Icon(Icons.delete_outline, size: 20),
                        color: const Color(0xFFD32F2F),
                      ),
                    ],
                  ],
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              _date(transmission.createdAt),
              style: const TextStyle(
                fontSize: 12,
                color: Color(0xFF78939A),
              ),
            ),
            const SizedBox(height: 14),
            LayoutBuilder(
              builder: (context, constraints) {
                final signature = transmission.hasSignature && signatureLoader != null
                    ? _SignaturePreview(
                        key: ValueKey('signature-${transmission.id}'),
                        id: transmission.id,
                        signerName: transmission.signerName,
                        signedAt: transmission.signedAt,
                        loader: signatureLoader!,
                      )
                    : null;
                final details = Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 18,
                    runSpacing: 10,
                    children: [
                      if (transmission.allItems.length == 1)
                        _InfoLine(
                          icon: Icons.inventory_2_outlined,
                          label: 'Quantité : ${transmission.quantity}',
                        ),
                      _InfoLine(
                        icon: Icons.person_pin_outlined,
                        label: transmission.beneficiary,
                      ),
                    ],
                  ),
                  if (transmission.allItems.length > 1) ...[
                    const SizedBox(height: 12),
                    Text(isDonation ? 'Matériel remis' : 'Matériel prêté',
                      style: const TextStyle(fontSize: 13,
                        fontWeight: FontWeight.w700, color: Color(0xFF214B55))),
                    const SizedBox(height: 6),
                    for (final item in transmission.allItems)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Text('${item.quantity} × ${item.label}',
                          style: const TextStyle(color: Color(0xFF345D66))),
                      ),
                  ],
                  if (transmission.content.trim().isNotEmpty) ...[
                    const SizedBox(height: 14),
                    Text(
                      isDonation ? 'Commentaire du don' : 'Commentaire du prêt',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF62818A),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      transmission.content,
                      style: const TextStyle(
                        height: 1.45,
                        color: Color(0xFF345D66),
                      ),
                    ),
                  ],
                  if (!isDonation &&
                      (transmission.loanStatus == LoanStatus.rendu ||
                          transmission.returnedAt != null)) ...[
                    const SizedBox(height: 14),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF3F9F5),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFD9E9DE)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Retour du matériel',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF286A45),
                            ),
                          ),
                          if (transmission.returnedAt != null) ...[
                            const SizedBox(height: 8),
                            _InfoLine(
                              icon: Icons.assignment_turned_in_outlined,
                              label:
                                  'Rendu le ${_date(transmission.returnedAt!)}${transmission.returnedBy == null ? '' : ' par ${transmission.returnedBy}'}',
                            ),
                          ],
                          const SizedBox(height: 10),
                          const Text(
                            'Commentaire au retour',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF416C53),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            (transmission.returnComment?.trim().isNotEmpty ?? false)
                                ? transmission.returnComment!.trim()
                                : 'Aucun commentaire renseigné.',
                            style: const TextStyle(
                              height: 1.4,
                              color: Color(0xFF345D48),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  ],
                );
                if (signature == null) return details;
                if (constraints.maxWidth < 650) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [details, const SizedBox(height: 14), signature],
                  );
                }
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: details),
                    const SizedBox(width: 18),
                    SizedBox(width: 215, child: signature),
                  ],
                );
              },
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Icon(Icons.person_outline, size: 16, color: accent),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Saisi par ${transmission.author}',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: accent,
                    ),
                  ),
                ),
              ],
            ),
            if (onMarkReturned != null || onSwitchType != null || onDelete != null) ...[
              const SizedBox(height: 16),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                alignment: WrapAlignment.start,
                children: [
                  if (onMarkReturned != null)
                    FilledButton.icon(
                      onPressed: markingReturned ? null : onMarkReturned,
                      icon: markingReturned
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.assignment_turned_in_outlined, size: 18),
                      label: Text(
                        markingReturned
                            ? 'Enregistrement…'
                            : 'Marquer comme rendu',
                      ),
                    ),
                  if (onSwitchType != null)
                    OutlinedButton.icon(
                      onPressed: switchingType ? null : onSwitchType,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF214B55),
                        side: const BorderSide(color: Color(0xFFB0BEC5)),
                      ),
                      icon: switchingType
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.swap_horiz_outlined, size: 18),
                      label: Text(
                        switchingType
                            ? 'Changement…'
                            : (isDonation ? 'Changer en prêt' : 'Changer en don'),
                      ),
                    ),
                  if (onDelete != null)
                    OutlinedButton.icon(
                      onPressed: deleting ? null : onDelete,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFFD32F2F),
                        side: const BorderSide(color: Color(0xFFFFCDD2)),
                      ),
                      icon: deleting
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Color(0xFFD32F2F),
                              ),
                            )
                          : const Icon(Icons.delete_outline, size: 18),
                      label: Text(deleting ? 'Suppression…' : 'Supprimer'),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SignaturePreview extends StatefulWidget {
  final String id;
  final String? signerName;
  final DateTime? signedAt;
  final Future<Uint8List> Function(String) loader;

  const _SignaturePreview({
    super.key,
    required this.id,
    required this.signerName,
    required this.signedAt,
    required this.loader,
  });

  @override
  State<_SignaturePreview> createState() => _SignaturePreviewState();
}

class _SignaturePreviewState extends State<_SignaturePreview> {
  late Future<Uint8List> _image;

  @override
  void initState() {
    super.initState();
    _image = widget.loader(widget.id);
  }

  @override
  void didUpdateWidget(covariant _SignaturePreview oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.id != widget.id) {
      _image = widget.loader(widget.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final signedAt = widget.signedAt?.toLocal();
    final date = signedAt == null
        ? null
        : '${signedAt.day.toString().padLeft(2, '0')}/'
          '${signedAt.month.toString().padLeft(2, '0')}/${signedAt.year} '
          '${signedAt.hour.toString().padLeft(2, '0')}:'
          '${signedAt.minute.toString().padLeft(2, '0')}';
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFFF7FBFC),
        border: Border.all(color: const Color(0xFFDCEBED)),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Signature à la remise',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
          const SizedBox(height: 5),
          Container(
            color: Colors.white,
            width: double.infinity,
            height: 98,
            child: FutureBuilder<Uint8List>(
              future: _image,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return const Center(child: Text('Signature indisponible',
                      style: TextStyle(fontSize: 11)));
                }
                if (!snapshot.hasData) {
                  return const Center(child: SizedBox(
                    height: 18,
                    width: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ));
                }
                return Image.memory(snapshot.data!, fit: BoxFit.contain,
                    gaplessPlayback: true);
              },
            ),
          ),
          if (widget.signerName != null && widget.signerName!.isNotEmpty) ...[
            const SizedBox(height: 5),
            Text(widget.signerName!, style: const TextStyle(fontSize: 12,
                fontWeight: FontWeight.w600)),
          ],
          if (date != null)
            Text(date, style: const TextStyle(fontSize: 11,
                color: Color(0xFF62818A))),
        ],
      ),
    );
  }
}

class _TypeChip extends StatelessWidget {
  final String label;
  final Color color;

  const _TypeChip({
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _LoanStatusChip extends StatelessWidget {
  final LoanStatus? status;

  const _LoanStatusChip({required this.status});

  @override
  Widget build(BuildContext context) {
    final returned = status == LoanStatus.rendu;
    final color = returned ? const Color(0xFF2E8B57) : const Color(0xFFD48724);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        returned ? 'Rendu' : 'En cours',
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _InfoLine extends StatelessWidget {
  final IconData icon;
  final String label;

  const _InfoLine({
    required this.icon,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 17, color: const Color(0xFF62818A)),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(
            color: Color(0xFF4C6E76),
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _ErrorState extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorState({
    required this.message,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, color: Colors.red, size: 42),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Réessayer'),
            ),
          ],
        ),
      ),
    );
  }
}
