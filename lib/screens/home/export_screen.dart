import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';
import 'package:file_saver/file_saver.dart';

class ExportScreen extends StatefulWidget {
  const ExportScreen({super.key});

  @override
  State<ExportScreen> createState() =>
      _ExportScreenState();
}

class _ExportScreenState
    extends State<ExportScreen> {
  final SupabaseClient _supabase =
      Supabase.instance.client;

  final GlobalKey _exportKey =
      GlobalKey();

  List<Map<String, dynamic>>
      _transactions = [];

  final Set<String> _selectedIds =
      <String>{};

  bool _isLoading = true;
  bool _isExportingPdf = false;
  bool _isExportingPng = false;
  bool _isExportingWord = false;

  double _totalRevenus = 0;
  double _totalDepenses = 0;

  static const Color bleuPrincipal =
      Color(0xFF3B82F6);

  static const Color fond =
      Color(0xFFF8FAFC);

  static const Color texteFonce =
      Color(0xFF0F172A);

  @override
  void initState() {
    super.initState();
    _chargerTransactions();
  }

  // ============================================================
  // CHARGER
  // ============================================================

  Future<void> _chargerTransactions() async {
    try {
      final user =
          _supabase.auth.currentUser;

      if (user == null) {
        throw Exception(
          'Utilisateur non connecté.',
        );
      }

      List<Map<String, dynamic>>
          data = [];

      try {
        final response =
            await _supabase
                .from('transactions')
                .select(
                  '*, categories(*)',
                )
                .eq(
                  'user_id',
                  user.id,
                )
                .order(
                  'created_at',
                  ascending: false,
                );

        data =
            List<Map<String, dynamic>>.from(
          response,
        );
      } catch (e) {
        debugPrint(
          'Relation categories indisponible : $e',
        );

        final response =
            await _supabase
                .from('transactions')
                .select('*')
                .eq(
                  'user_id',
                  user.id,
                )
                .order(
                  'created_at',
                  ascending: false,
                );

        data =
            List<Map<String, dynamic>>.from(
          response,
        );
      }

      if (!mounted) return;

      final ids =
          data.map(
        (transaction) =>
            _getId(transaction),
      );

      setState(() {
        _transactions = data;
        _selectedIds
          ..clear()
          ..addAll(ids);

        _recalculerTotaux();
        _isLoading = false;
      });
    } catch (e) {
      debugPrint(
        'Erreur chargement export : $e',
      );

      if (!mounted) return;

      setState(() {
        _isLoading = false;
      });

      _afficherMessage(
        'Impossible de charger les transactions.',
        Colors.red,
      );
    }
  }

  // ============================================================
  // ID
  // ============================================================

  String _getId(
    Map<String, dynamic> transaction,
  ) {
    return transaction['id']
            ?.toString() ??
        '';
  }

  // ============================================================
  // MONTANT
  // ============================================================

  double _getMontant(
    Map<String, dynamic> transaction,
  ) {
    final valeur =
        transaction['amount'] ??
            transaction['montant'];

    return double.tryParse(
          valeur?.toString() ?? '0',
        ) ??
        0;
  }

  // ============================================================
  // NOTE
  // ============================================================

  String _getNote(
    Map<String, dynamic> transaction,
  ) {
    final valeur =
        transaction['note'] ??
            transaction['notes'] ??
            transaction['description'] ??
            transaction['titre'];

    if (valeur == null) {
      return 'Transaction';
    }

    final texte =
        valeur.toString().trim();

    return texte.isEmpty
        ? 'Transaction'
        : texte;
  }

  // ============================================================
  // CATEGORIE
  // ============================================================

  String _getCategorie(
    Map<String, dynamic> transaction,
  ) {
    final category =
        transaction['categories'];

    if (category is Map) {
      final nom =
          category['name'] ??
              category['nom'];

      if (nom != null &&
          nom.toString().trim().isNotEmpty) {
        return nom.toString();
      }
    }

    final directe =
        transaction['categorie'];

    if (directe != null &&
        directe
            .toString()
            .trim()
            .isNotEmpty) {
      return directe.toString();
    }

    return 'Général';
  }

  // ============================================================
  // TYPE
  // ============================================================

  String _getType(
    Map<String, dynamic> transaction,
  ) {
    final type =
        transaction['type']
                ?.toString()
                .toLowerCase()
                .trim() ??
            '';

    if (type == 'expense' ||
        type == 'depense' ||
        type == 'dépense') {
      return 'Dépense';
    }

    if (type == 'income' ||
        type == 'revenu') {
      return 'Revenu';
    }

    return transaction['type']
            ?.toString() ??
        '-';
  }

  // ============================================================
  // DATE
  // ============================================================

  String _getDate(
    Map<String, dynamic> transaction,
  ) {
    final valeur =
        transaction['date'] ??
            transaction['created_at'] ??
            transaction['createdAt'];

    if (valeur == null) {
      return '-';
    }

    try {
      final date =
          DateTime.parse(
        valeur.toString(),
      );

      return '${date.day.toString().padLeft(2, '0')}/'
          '${date.month.toString().padLeft(2, '0')}/'
          '${date.year}';
    } catch (_) {
      return valeur.toString();
    }
  }

  // ============================================================
  // FORMAT
  // ============================================================

  String _formatMontant(
    double montant,
  ) {
    return '${montant.toStringAsFixed(0)} FCFA';
  }

  // ============================================================
  // NOM UTILISATEUR
  // ============================================================

  String _getNomUtilisateur() {
    final user =
        _supabase.auth.currentUser;

    final nom =
        user?.userMetadata?[
                'full_name'] ??
            user?.userMetadata?[
                'nom_complet'] ??
            user?.userMetadata?[
                'name'];

    if (nom == null) {
      return 'Utilisateur';
    }

    final texte =
        nom.toString().trim();

    return texte.isEmpty
        ? 'Utilisateur'
        : texte;
  }

  // ============================================================
  // TRANSACTIONS SELECTIONNEES
  // ============================================================

  List<Map<String, dynamic>>
      get _transactionsSelectionnees {
    return _transactions
        .where(
          (transaction) =>
              _selectedIds.contains(
            _getId(transaction),
          ),
        )
        .toList();
  }

  // ============================================================
  // TOTAL REVENUS
  // ============================================================

  double _totalRevenusPour(
    List<Map<String, dynamic>>
        transactions,
  ) {
    double total = 0;

    for (final transaction
        in transactions) {
      final type =
          transaction['type']
                  ?.toString()
                  .toLowerCase()
                  .trim() ??
              '';

      if (type == 'income' ||
          type == 'revenu') {
        total +=
            _getMontant(transaction);
      }
    }

    return total;
  }

  // ============================================================
  // TOTAL DEPENSES
  // ============================================================

  double _totalDepensesPour(
    List<Map<String, dynamic>>
        transactions,
  ) {
    double total = 0;

    for (final transaction
        in transactions) {
      final type =
          transaction['type']
                  ?.toString()
                  .toLowerCase()
                  .trim() ??
              '';

      if (type == 'expense' ||
          type == 'depense' ||
          type == 'dépense') {
        total +=
            _getMontant(transaction);
      }
    }

    return total;
  }

  // ============================================================
  // RECALCUL
  // ============================================================

  void _recalculerTotaux() {
    final selected =
        _transactionsSelectionnees;

    _totalRevenus =
        _totalRevenusPour(
      selected,
    );

    _totalDepenses =
        _totalDepensesPour(
      selected,
    );
  }

  // ============================================================
  // TOUT SELECTIONNER
  // ============================================================

  void _selectionnerToutes(
    bool selected,
  ) {
    setState(() {
      if (selected) {
        _selectedIds
          ..clear()
          ..addAll(
            _transactions.map(
              _getId,
            ),
          );
      } else {
        _selectedIds.clear();
      }

      _recalculerTotaux();
    });
  }

  // ============================================================
  // SELECTION
  // ============================================================

  void _toggleSelection(
    String id,
  ) {
    setState(() {
      if (_selectedIds
          .contains(id)) {
        _selectedIds.remove(id);
      } else {
        _selectedIds.add(id);
      }

      _recalculerTotaux();
    });
  }

  // ============================================================
  // SELECTIONNER LES TRANSACTIONS
  // ============================================================

  Future<void>
      _ouvrirSelectionTransactions() async {
    final temp =
        <String>{..._selectedIds};

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor:
          Colors.white,
      shape:
          const RoundedRectangleBorder(
        borderRadius:
            BorderRadius.vertical(
          top: Radius.circular(24),
        ),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (
            context,
            setSheetState,
          ) {
            final toutSelectionne =
                _transactions.isNotEmpty &&
                    temp.length ==
                        _transactions.length;

            return SafeArea(
              child: SizedBox(
                height:
                    MediaQuery.of(context)
                            .size
                            .height *
                        0.80,
                child: Column(
                  children: [
                    Padding(
                      padding:
                          const EdgeInsets
                              .fromLTRB(
                        20,
                        20,
                        12,
                        10,
                      ),
                      child: Row(
                        children: [
                          const Expanded(
                            child:
                                Text(
                              'Choisir les transactions',
                              style:
                                  TextStyle(
                                fontSize:
                                    20,
                                fontWeight:
                                    FontWeight.bold,
                                color:
                                    texteFonce,
                              ),
                            ),
                          ),
                          IconButton(
                            onPressed: () {
                              Navigator.pop(
                                sheetContext,
                              );
                            },
                            icon:
                                const Icon(
                              Icons.close,
                            ),
                          ),
                        ],
                      ),
                    ),

                    CheckboxListTile(
                      value:
                          toutSelectionne,
                      onChanged:
                          (value) {
                        setSheetState(() {
                          if (value ==
                              true) {
                            temp
                              ..clear()
                              ..addAll(
                                _transactions
                                    .map(
                                  _getId,
                                ),
                              );
                          } else {
                            temp.clear();
                          }
                        });
                      },
                      title:
                          const Text(
                        'Sélectionner tout',
                        style:
                            TextStyle(
                          fontWeight:
                              FontWeight.bold,
                        ),
                      ),
                    ),

                    const Divider(),

                    Expanded(
                      child:
                          ListView.separated(
                        padding:
                            const EdgeInsets
                                .all(
                          16,
                        ),
                        itemCount:
                            _transactions
                                .length,
                        separatorBuilder:
                            (_, __) =>
                                const SizedBox(
                          height: 8,
                        ),
                        itemBuilder:
                            (
                          context,
                          index,
                        ) {
                          final transaction =
                              _transactions[
                                  index];

                          final id =
                              _getId(
                            transaction,
                          );

                          final selected =
                              temp.contains(
                            id,
                          );

                          final type =
                              _getType(
                            transaction,
                          );

                          final montant =
                              _getMontant(
                            transaction,
                          );

                          final couleur =
                              type ==
                                      'Revenu'
                                  ? Colors
                                      .green
                                  : Colors
                                      .red;

                          return Container(
                            decoration:
                                BoxDecoration(
                              color:
                                  Colors.white,
                              borderRadius:
                                  BorderRadius
                                      .circular(
                                14,
                              ),
                              border:
                                  Border.all(
                                color:
                                    selected
                                        ? couleur
                                        : Colors
                                            .black12,
                              ),
                            ),
                            child:
                                CheckboxListTile(
                              value:
                                  selected,
                              onChanged:
                                  (value) {
                                setSheetState(
                                  () {
                                    if (value ==
                                        true) {
                                      temp.add(
                                        id,
                                      );
                                    } else {
                                      temp.remove(
                                        id,
                                      );
                                    }
                                  },
                                );
                              },
                              title:
                                  Text(
                                _getNote(
                                  transaction,
                                ),
                                maxLines:
                                    1,
                                overflow:
                                    TextOverflow
                                        .ellipsis,
                                style:
                                    const TextStyle(
                                  fontWeight:
                                      FontWeight
                                          .w600,
                                ),
                              ),
                              subtitle:
                                  Text(
                                '${_getDate(transaction)} • '
                                '${_getCategorie(transaction)}',
                              ),
                              secondary:
                                  Text(
                                '${type == 'Revenu' ? '+' : '-'}'
                                '${_formatMontant(montant)}',
                                style:
                                    TextStyle(
                                  color:
                                      couleur,
                                  fontWeight:
                                      FontWeight
                                          .bold,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),

                    Padding(
                      padding:
                          const EdgeInsets
                              .all(
                        16,
                      ),
                      child:
                          SizedBox(
                        width:
                            double.infinity,
                        height:
                            52,
                        child:
                            ElevatedButton(
                          onPressed: () {
                            setState(() {
                              _selectedIds
                                ..clear()
                                ..addAll(
                                  temp,
                                );

                              _recalculerTotaux();
                            });

                            Navigator.pop(
                              sheetContext,
                            );
                          },
                          style:
                              ElevatedButton
                                  .styleFrom(
                            backgroundColor:
                                bleuPrincipal,
                            foregroundColor:
                                Colors.white,
                            elevation:
                                0,
                            shape:
                                RoundedRectangleBorder(
                              borderRadius:
                                  BorderRadius
                                      .circular(
                                14,
                              ),
                            ),
                          ),
                          child:
                              Text(
                            'Valider (${temp.length})',
                            style:
                                const TextStyle(
                              fontWeight:
                                  FontWeight
                                      .bold,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  // ============================================================
  // PDF
  // ============================================================

  Future<void> _exporterPdf() async {
    final selected =
        _transactionsSelectionnees;

    if (selected.isEmpty) {
      _afficherMessage(
        'Sélectionnez au moins une transaction.',
        Colors.orange,
      );
      return;
    }

    setState(() {
      _isExportingPdf = true;
    });

    try {
      final revenus =
          _totalRevenusPour(
        selected,
      );

      final depenses =
          _totalDepensesPour(
        selected,
      );

      final pdf =
          pw.Document();

      pdf.addPage(
        pw.MultiPage(
          pageFormat:
              PdfPageFormat.a4,
          margin:
              const pw.EdgeInsets
                  .all(
            30,
          ),
          build: (context) {
            return [
              pw.Text(
                'MoneyManager',
                style:
                    pw.TextStyle(
                  fontSize:
                      25,
                  fontWeight:
                      pw.FontWeight
                          .bold,
                  color:
                      PdfColors
                          .blue700,
                ),
              ),

              pw.SizedBox(
                height: 8,
              ),

              pw.Text(
                'Export de mes données financières',
                style:
                    const pw.TextStyle(
                  fontSize:
                      18,
                ),
              ),

              pw.SizedBox(
                height: 5,
              ),

              pw.Text(
                'Utilisateur : '
                '${_getNomUtilisateur()}',
              ),

              pw.SizedBox(
                height: 20,
              ),

              pw.Text(
                'Résumé financier',
                style:
                    pw.TextStyle(
                  fontSize:
                      16,
                  fontWeight:
                      pw.FontWeight
                          .bold,
                ),
              ),

              pw.SizedBox(
                height: 10,
              ),

              pw.Text(
                'Transactions exportées : '
                '${selected.length}',
              ),

              pw.Text(
                'Total revenus : '
                '${_formatMontant(revenus)}',
              ),

              pw.Text(
                'Total dépenses : '
                '${_formatMontant(depenses)}',
              ),

              pw.Text(
                'Solde : '
                '${_formatMontant(revenus - depenses)}',
              ),

              pw.SizedBox(
                height: 25,
              ),

              pw.Text(
                'Détail des transactions',
                style:
                    pw.TextStyle(
                  fontSize:
                      16,
                  fontWeight:
                      pw.FontWeight
                          .bold,
                ),
              ),

              pw.SizedBox(
                height: 10,
              ),

              pw.TableHelper
                  .fromTextArray(
                headers: [
                  'Date',
                  'Note',
                  'Catégorie',
                  'Type',
                  'Montant',
                ],
                data:
                    selected
                        .map(
                  (transaction) {
                    return [
                      _getDate(
                        transaction,
                      ),
                      _getNote(
                        transaction,
                      ),
                      _getCategorie(
                        transaction,
                      ),
                      _getType(
                        transaction,
                      ),
                      _formatMontant(
                        _getMontant(
                          transaction,
                        ),
                      ),
                    ];
                  },
                ).toList(),
                headerStyle:
                    pw.TextStyle(
                  fontWeight:
                      pw.FontWeight
                          .bold,
                  fontSize:
                      8,
                ),
                cellStyle:
                    const pw.TextStyle(
                  fontSize:
                      7,
                ),
                cellPadding:
                    const pw.EdgeInsets
                        .all(
                  5,
                ),
              ),

              pw.SizedBox(
                height: 20,
              ),

              pw.Text(
                'Nombre total : '
                '${selected.length}',
                style:
                    pw.TextStyle(
                  fontWeight:
                      pw.FontWeight
                          .bold,
                ),
              ),

              pw.Text(
                'Document généré par MoneyManager.',
                style:
                    const pw.TextStyle(
                  fontSize:
                      9,
                  color:
                      PdfColors
                          .grey600,
                ),
              ),
            ];
          },
        ),
      );

      final bytes =
          Uint8List.fromList(
        await pdf.save(),
      );

      await FileSaver.instance
          .saveFile(
        name:
            'MoneyManager_transactions',
        bytes:
            bytes,
        fileExtension:
            'pdf',
        mimeType:
            MimeType.pdf,
      );

      if (!mounted) return;

      _afficherMessage(
        'PDF enregistré avec les transactions sélectionnées.',
        Colors.green,
      );
    } catch (e) {
      debugPrint(
        'Erreur PDF : $e',
      );

      if (mounted) {
        _afficherMessage(
          'Erreur lors de la création du PDF.',
          Colors.red,
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isExportingPdf =
              false;
        });
      }
    }
  }

  // ============================================================
  // PNG
  // ============================================================

  Future<void> _exporterPng() async {
    final selected =
        _transactionsSelectionnees;

    if (selected.isEmpty) {
      _afficherMessage(
        'Sélectionnez au moins une transaction.',
        Colors.orange,
      );
      return;
    }

    setState(() {
      _isExportingPng = true;
    });

    try {
      await Future.delayed(
        const Duration(
          milliseconds: 200,
        ),
      );

      final boundary =
          _exportKey.currentContext
                  ?.findRenderObject()
              as RenderRepaintBoundary?;

      if (boundary == null) {
        throw Exception(
          'Impossible de capturer le résumé.',
        );
      }

      final image =
          await boundary.toImage(
        pixelRatio: 3,
      );

      final byteData =
          await image.toByteData(
        format:
            ui.ImageByteFormat
                .png,
      );

      if (byteData == null) {
        throw Exception(
          'Impossible de générer le PNG.',
        );
      }

      final bytes =
          byteData.buffer
              .asUint8List();

      await FileSaver.instance
          .saveFile(
        name:
            'MoneyManager_resume',
        bytes:
            bytes,
        fileExtension:
            'png',
        mimeType:
            MimeType.png,
      );

      if (!mounted) return;

      _afficherMessage(
        'Image PNG enregistrée avec succès.',
        Colors.green,
      );
    } catch (e) {
      debugPrint(
        'Erreur PNG : $e',
      );

      if (mounted) {
        _afficherMessage(
          'Erreur lors de la création du PNG.',
          Colors.red,
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isExportingPng =
              false;
        });
      }
    }
  }

  // ============================================================
  // WORD
  // ============================================================

  Future<void> _exporterWord() async {
    final selected =
        _transactionsSelectionnees;

    if (selected.isEmpty) {
      _afficherMessage(
        'Sélectionnez au moins une transaction.',
        Colors.orange,
      );
      return;
    }

    setState(() {
      _isExportingWord =
          true;
    });

    try {
      final revenus =
          _totalRevenusPour(
        selected,
      );

      final depenses =
          _totalDepensesPour(
        selected,
      );

      final buffer =
          StringBuffer();

      buffer.writeln(
        '<!DOCTYPE html>',
      );

      buffer.writeln(
        '<html><head>',
      );

      buffer.writeln(
        '<meta charset="UTF-8">',
      );

      buffer.writeln(
        '<title>MoneyManager</title>',
      );

      buffer.writeln(
        '''
<style>
body {
  font-family: Arial, sans-serif;
  margin: 30px;
}
h1 {
  color: #2563EB;
}
table {
  width: 100%;
  border-collapse: collapse;
}
th {
  background: #3B82F6;
  color: white;
  padding: 8px;
}
td {
  border: 1px solid #CCCCCC;
  padding: 8px;
}
</style>
''',
      );

      buffer.writeln(
        '</head><body>',
      );

      buffer.writeln(
        '<h1>MoneyManager</h1>',
      );

      buffer.writeln(
        '<h2>Export de mes données financières</h2>',
      );

      buffer.writeln(
        '<p><strong>Utilisateur :</strong> '
        '${_getNomUtilisateur()}</p>',
      );

      buffer.writeln(
        '<h2>Résumé financier</h2>',
      );

      buffer.writeln(
        '<p>Transactions exportées : '
        '${selected.length}</p>',
      );

      buffer.writeln(
        '<p>Total revenus : '
        '${_formatMontant(revenus)}</p>',
      );

      buffer.writeln(
        '<p>Total dépenses : '
        '${_formatMontant(depenses)}</p>',
      );

      buffer.writeln(
        '<p>Solde : '
        '${_formatMontant(revenus - depenses)}</p>',
      );

      buffer.writeln(
        '<h2>Détail des transactions</h2>',
      );

      buffer.writeln(
        '<table>',
      );

      buffer.writeln(
        '<tr>'
        '<th>Date</th>'
        '<th>Note</th>'
        '<th>Catégorie</th>'
        '<th>Type</th>'
        '<th>Montant</th>'
        '</tr>',
      );

      for (final transaction
          in selected) {
        buffer.writeln(
          '<tr>'
          '<td>${_getDate(transaction)}</td>'
          '<td>${_getNote(transaction)}</td>'
          '<td>${_getCategorie(transaction)}</td>'
          '<td>${_getType(transaction)}</td>'
          '<td>${_formatMontant(_getMontant(transaction))}</td>'
          '</tr>',
        );
      }

      buffer.writeln(
        '</table>',
      );

      buffer.writeln(
        '<p>Document généré par MoneyManager.</p>',
      );

      buffer.writeln(
        '</body></html>',
      );

      final bytes =
          Uint8List.fromList(
        buffer
            .toString()
            .codeUnits,
      );

      await FileSaver.instance
          .saveFile(
        name:
            'MoneyManager_transactions',
        bytes:
            bytes,
        fileExtension:
            'doc',
        mimeType:
            MimeType.custom,
        customMimeType:
            'application/msword',
      );

      if (!mounted) return;

      _afficherMessage(
        'Document Word enregistré avec succès.',
        Colors.green,
      );
    } catch (e) {
      debugPrint(
        'Erreur Word : $e',
      );

      if (mounted) {
        _afficherMessage(
          'Erreur lors de la création du document Word.',
          Colors.red,
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isExportingWord =
              false;
        });
      }
    }
  }

  // ============================================================
  // PARTAGER PDF
  // ============================================================

  Future<void> _partagerPdf() async {
    final selected =
        _transactionsSelectionnees;

    if (selected.isEmpty) {
      _afficherMessage(
        'Sélectionnez au moins une transaction.',
        Colors.orange,
      );
      return;
    }

    try {
      final pdf =
          pw.Document();

      pdf.addPage(
        pw.MultiPage(
          pageFormat:
              PdfPageFormat.a4,
          build: (context) {
            return [
              pw.Text(
                'MoneyManager',
                style:
                    pw.TextStyle(
                  fontSize:
                      24,
                  fontWeight:
                      pw.FontWeight
                          .bold,
                  color:
                      PdfColors
                          .blue700,
                ),
              ),

              pw.SizedBox(
                height: 10,
              ),

              pw.Text(
                'Utilisateur : '
                '${_getNomUtilisateur()}',
              ),

              pw.SizedBox(
                height: 15,
              ),

              pw.Text(
                'Transactions sélectionnées : '
                '${selected.length}',
              ),

              pw.Text(
                'Total revenus : '
                '${_formatMontant(_totalRevenusPour(selected))}',
              ),

              pw.Text(
                'Total dépenses : '
                '${_formatMontant(_totalDepensesPour(selected))}',
              ),

              pw.Text(
                'Solde : '
                '${_formatMontant(_totalRevenusPour(selected) - _totalDepensesPour(selected))}',
              ),

              pw.SizedBox(
                height: 20,
              ),

              pw.TableHelper
                  .fromTextArray(
                headers: [
                  'Date',
                  'Note',
                  'Catégorie',
                  'Type',
                  'Montant',
                ],
                data:
                    selected
                        .map(
                  (t) => [
                    _getDate(t),
                    _getNote(t),
                    _getCategorie(t),
                    _getType(t),
                    _formatMontant(
                      _getMontant(t),
                    ),
                  ],
                ).toList(),
              ),
            ];
          },
        ),
      );

      final bytes =
          Uint8List.fromList(
        await pdf.save(),
      );

      final xFile =
          XFile.fromData(
        bytes,
        mimeType:
            'application/pdf',
        name:
            'MoneyManager_transactions.pdf',
      );

      await Share.shareXFiles(
        [xFile],
        text:
            'Mes transactions MoneyManager',
        subject:
            'Export MoneyManager',
      );
    } catch (e) {
      debugPrint(
        'Erreur partage : $e',
      );

      if (mounted) {
        _afficherMessage(
          'Impossible de partager le fichier.',
          Colors.red,
        );
      }
    }
  }

  // ============================================================
  // MESSAGE
  // ============================================================

  void _afficherMessage(
    String message,
    Color couleur,
  ) {
    if (!mounted) return;

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(
      SnackBar(
        content:
            Text(message),
        backgroundColor:
            couleur,
        behavior:
            SnackBarBehavior
                .floating,
      ),
    );
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(
    BuildContext context,
  ) {
    final selectedCount =
        _transactionsSelectionnees
            .length;

    final allSelected =
        _transactions.isNotEmpty &&
            selectedCount ==
                _transactions.length;

    return Scaffold(
      backgroundColor:
          const Color(
        0xFF1E293B,
      ),
      body:
          SafeArea(
        child:
            Center(
          child:
              Container(
            constraints:
                const BoxConstraints(
              maxWidth:
                  420,
            ),
            color:
                fond,
            child:
                Scaffold(
              backgroundColor:
                  Colors.transparent,

              appBar:
                  AppBar(
                backgroundColor:
                    Colors.white,
                elevation:
                    0,
                leading:
                    IconButton(
                  icon:
                      const Icon(
                    Icons.arrow_back,
                    color:
                        texteFonce,
                  ),
                  onPressed:
                      () {
                    Navigator.pop(
                      context,
                    );
                  },
                ),
                title:
                    const Text(
                  'Exporter les données',
                  style:
                      TextStyle(
                    color:
                        texteFonce,
                    fontWeight:
                        FontWeight.bold,
                  ),
                ),
              ),

              body:
                  _isLoading
                      ? const Center(
                          child:
                              CircularProgressIndicator(
                            color:
                                bleuPrincipal,
                          ),
                        )
                      : RefreshIndicator(
                          color:
                              bleuPrincipal,
                          onRefresh:
                              _chargerTransactions,
                          child:
                              SingleChildScrollView(
                            physics:
                                const AlwaysScrollableScrollPhysics(),
                            padding:
                                const EdgeInsets.all(
                              20,
                            ),
                            child:
                                Column(
                              crossAxisAlignment:
                                  CrossAxisAlignment.start,
                              children: [
                                // =================================================
                                // RESUME
                                // =================================================

                                RepaintBoundary(
                                  key:
                                      _exportKey,
                                  child:
                                      Container(
                                    width:
                                        double.infinity,
                                    padding:
                                        const EdgeInsets.all(
                                      22,
                                    ),
                                    decoration:
                                        BoxDecoration(
                                      color:
                                          Colors.white,
                                      borderRadius:
                                          BorderRadius.circular(
                                        18,
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color:
                                              Colors.black.withValues(
                                            alpha:
                                                0.05,
                                          ),
                                          blurRadius:
                                              15,
                                          offset:
                                              const Offset(
                                            0,
                                            5,
                                          ),
                                        ),
                                      ],
                                    ),
                                    child:
                                        Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        const Text(
                                          'Résumé financier',
                                          style:
                                              TextStyle(
                                            fontSize:
                                                20,
                                            fontWeight:
                                                FontWeight.bold,
                                            color:
                                                texteFonce,
                                          ),
                                        ),

                                        const SizedBox(
                                          height:
                                              6,
                                        ),

                                        Text(
                                          '$selectedCount transaction(s) sélectionnée(s)',
                                          style:
                                              const TextStyle(
                                            color:
                                                Colors.grey,
                                            fontSize:
                                                13,
                                          ),
                                        ),

                                        const SizedBox(
                                          height:
                                              22,
                                        ),

                                        _buildResumeRow(
                                          'Total des revenus',
                                          _formatMontant(
                                            _totalRevenus,
                                          ),
                                          Colors.green,
                                          Icons
                                              .arrow_upward,
                                        ),

                                        const SizedBox(
                                          height:
                                              12,
                                        ),

                                        _buildResumeRow(
                                          'Total des dépenses',
                                          _formatMontant(
                                            _totalDepenses,
                                          ),
                                          Colors.red,
                                          Icons
                                              .arrow_downward,
                                        ),

                                        const SizedBox(
                                          height:
                                              12,
                                        ),

                                        _buildResumeRow(
                                          'Solde',
                                          _formatMontant(
                                            _totalRevenus -
                                                _totalDepenses,
                                          ),
                                          bleuPrincipal,
                                          Icons
                                              .account_balance_wallet,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),

                                const SizedBox(
                                  height:
                                      25,
                                ),

                                // =================================================
                                // SELECTION
                                // =================================================

                                const Text(
                                  'Transactions à exporter',
                                  style:
                                      TextStyle(
                                    fontSize:
                                        19,
                                    fontWeight:
                                        FontWeight.bold,
                                    color:
                                        texteFonce,
                                  ),
                                ),

                                const SizedBox(
                                  height:
                                      8,
                                ),

                                const Text(
                                  'Choisissez les transactions qui doivent apparaître dans le fichier exporté.',
                                  style:
                                      TextStyle(
                                    color:
                                        Colors.grey,
                                    fontSize:
                                        13,
                                  ),
                                ),

                                const SizedBox(
                                  height:
                                      15,
                                ),

                                Container(
                                  decoration:
                                      BoxDecoration(
                                    color:
                                        Colors.white,
                                    borderRadius:
                                        BorderRadius.circular(
                                      16,
                                    ),
                                    border:
                                        Border.all(
                                      color:
                                          Colors.black12,
                                    ),
                                  ),
                                  child:
                                      CheckboxListTile(
                                    value:
                                        allSelected,
                                    onChanged:
                                        (value) {
                                      _selectionnerToutes(
                                        value ==
                                            true,
                                      );
                                    },
                                    title:
                                        const Text(
                                      'Sélectionner toutes',
                                      style:
                                          TextStyle(
                                        fontWeight:
                                            FontWeight.bold,
                                      ),
                                    ),
                                    subtitle:
                                        Text(
                                      '$selectedCount sur ${_transactions.length} sélectionnée(s)',
                                    ),
                                    activeColor:
                                        bleuPrincipal,
                                  ),
                                ),

                                const SizedBox(
                                  height:
                                      12,
                                ),

                                InkWell(
                                  onTap:
                                      _ouvrirSelectionTransactions,
                                  borderRadius:
                                      BorderRadius.circular(
                                    18,
                                  ),
                                  child:
                                      Container(
                                    width:
                                        double.infinity,
                                    padding:
                                        const EdgeInsets.all(
                                      16,
                                    ),
                                    decoration:
                                        BoxDecoration(
                                      color:
                                          Colors.white,
                                      borderRadius:
                                          BorderRadius.circular(
                                        18,
                                      ),
                                      border:
                                          Border.all(
                                        color:
                                            Colors.black12,
                                      ),
                                    ),
                                    child:
                                        const Row(
                                      children: [
                                        Icon(
                                          Icons
                                              .checklist,
                                          color:
                                              bleuPrincipal,
                                          size:
                                              28,
                                        ),
                                        SizedBox(
                                          width:
                                              14,
                                        ),
                                        Expanded(
                                          child:
                                              Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                'Choisir manuellement',
                                                style:
                                                    TextStyle(
                                                  fontWeight:
                                                      FontWeight.bold,
                                                  color:
                                                      texteFonce,
                                                ),
                                              ),
                                              SizedBox(
                                                height:
                                                    5,
                                              ),
                                              Text(
                                                'Sélectionner uniquement certaines transactions.',
                                                style:
                                                    TextStyle(
                                                  fontSize:
                                                      12,
                                                  color:
                                                      Colors.grey,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        Icon(
                                          Icons
                                              .chevron_right,
                                          color:
                                              Colors.grey,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),

                                const SizedBox(
                                  height:
                                      30,
                                ),

                                // =================================================
                                // EXPORT
                                // =================================================

                                const Text(
                                  'Exporter',
                                  style:
                                      TextStyle(
                                    fontSize:
                                        19,
                                    fontWeight:
                                        FontWeight.bold,
                                    color:
                                        texteFonce,
                                  ),
                                ),

                                const SizedBox(
                                  height:
                                      8,
                                ),

                                Text(
                                  selectedCount ==
                                          0
                                      ? 'Aucune transaction sélectionnée.'
                                      : '$selectedCount transaction(s) seront exportée(s).',
                                  style:
                                      const TextStyle(
                                    color:
                                        Colors.grey,
                                    fontSize:
                                        13,
                                  ),
                                ),

                                const SizedBox(
                                  height:
                                      20,
                                ),

                                _buildExportCard(
                                  icon:
                                      Icons.picture_as_pdf,
                                  title:
                                      'Exporter en PDF',
                                  description:
                                      'Résumé + détail de toutes les transactions sélectionnées.',
                                  color:
                                      Colors.red,
                                  loading:
                                      _isExportingPdf,
                                  onTap:
                                      _exporterPdf,
                                ),

                                const SizedBox(
                                  height:
                                      14,
                                ),

                                _buildExportCard(
                                  icon:
                                      Icons.image,
                                  title:
                                      'Exporter en PNG',
                                  description:
                                      'Enregistrer une image du résumé financier.',
                                  color:
                                      Colors.blue,
                                  loading:
                                      _isExportingPng,
                                  onTap:
                                      _exporterPng,
                                ),

                                const SizedBox(
                                  height:
                                      14,
                                ),

                                _buildExportCard(
                                  icon:
                                      Icons.description_outlined,
                                  title:
                                      'Exporter en Word',
                                  description:
                                      'Résumé + détail des transactions sélectionnées.',
                                  color:
                                      const Color(
                                    0xFF2563EB,
                                  ),
                                  loading:
                                      _isExportingWord,
                                  onTap:
                                      _exporterWord,
                                ),

                                const SizedBox(
                                  height:
                                      14,
                                ),

                                _buildShareCard(),

                                const SizedBox(
                                  height:
                                      25,
                                ),

                                Container(
                                  padding:
                                      const EdgeInsets.all(
                                    16,
                                  ),
                                  decoration:
                                      BoxDecoration(
                                    color:
                                        bleuPrincipal.withValues(
                                      alpha:
                                          0.08,
                                    ),
                                    borderRadius:
                                        BorderRadius.circular(
                                      16,
                                    ),
                                  ),
                                  child:
                                      const Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Icon(
                                        Icons.info_outline,
                                        color:
                                            bleuPrincipal,
                                      ),
                                      SizedBox(
                                        width:
                                            12,
                                      ),
                                      Expanded(
                                        child:
                                            Text(
                                          'Les fichiers exportés contiennent uniquement les transactions sélectionnées de l’utilisateur actuellement connecté.',
                                          style:
                                              TextStyle(
                                            fontSize:
                                                12,
                                            color:
                                                Color(0xFF475569),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),

                                const SizedBox(
                                  height:
                                      20,
                                ),
                              ],
                            ),
                          ),
                        ),
            ),
          ),
        ),
      ),
    );
  }

  // ============================================================
  // LIGNE RESUME
  // ============================================================

  Widget _buildResumeRow(
    String title,
    String amount,
    Color color,
    IconData icon,
  ) {
    return Row(
      children: [
        Container(
          width:
              42,
          height:
              42,
          decoration:
              BoxDecoration(
            color:
                color.withValues(
              alpha:
                  0.10,
            ),
            borderRadius:
                BorderRadius.circular(
              12,
            ),
          ),
          child:
              Icon(
            icon,
            color:
                color,
            size:
                20,
          ),
        ),

        const SizedBox(
          width:
              12,
        ),

        Expanded(
          child:
              Text(
            title,
            style:
                const TextStyle(
              fontSize:
                  13,
              color:
                  Colors.black54,
            ),
          ),
        ),

        Text(
          amount,
          style:
              TextStyle(
            fontSize:
                14,
            fontWeight:
                FontWeight.bold,
            color:
                color,
          ),
        ),
      ],
    );
  }

  // ============================================================
  // CARTE EXPORT
  // ============================================================

  Widget _buildExportCard({
    required IconData icon,
    required String title,
    required String description,
    required Color color,
    required bool loading,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap:
          loading
              ? null
              : onTap,
      borderRadius:
          BorderRadius.circular(
        18,
      ),
      child:
          Container(
        padding:
            const EdgeInsets.all(
          16,
        ),
        decoration:
            BoxDecoration(
          color:
              Colors.white,
          borderRadius:
              BorderRadius.circular(
            18,
          ),
          border:
              Border.all(
            color:
                Colors.black12,
          ),
        ),
        child:
            Row(
          children: [
            Container(
              width:
                  48,
              height:
                  48,
              decoration:
                  BoxDecoration(
                color:
                    color.withValues(
                  alpha:
                      0.10,
                ),
                borderRadius:
                    BorderRadius.circular(
                  14,
                ),
              ),
              child:
                  loading
                      ? const Padding(
                          padding:
                              EdgeInsets.all(
                            12,
                          ),
                          child:
                              CircularProgressIndicator(
                            strokeWidth:
                                2,
                          ),
                        )
                      : Icon(
                          icon,
                          color:
                              color,
                          size:
                              25,
                        ),
            ),

            const SizedBox(
              width:
                  14,
            ),

            Expanded(
              child:
                  Column(
                crossAxisAlignment:
                    CrossAxisAlignment
                        .start,
                children: [
                  Text(
                    title,
                    style:
                        const TextStyle(
                      fontSize:
                          15,
                      fontWeight:
                          FontWeight.bold,
                      color:
                          texteFonce,
                    ),
                  ),

                  const SizedBox(
                    height:
                        5,
                  ),

                  Text(
                    description,
                    style:
                        const TextStyle(
                      fontSize:
                          12,
                      color:
                          Colors.grey,
                    ),
                  ),
                ],
              ),
            ),

            const Icon(
              Icons.chevron_right,
              color:
                  Colors.grey,
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // PARTAGE
  // ============================================================

  Widget _buildShareCard() {
    return InkWell(
      onTap:
          _transactionsSelectionnees
                  .isEmpty
              ? null
              : _partagerPdf,
      borderRadius:
          BorderRadius.circular(
        18,
      ),
      child:
          Container(
        padding:
            const EdgeInsets.all(
          16,
        ),
        decoration:
            BoxDecoration(
          color:
              Colors.white,
          borderRadius:
              BorderRadius.circular(
            18,
          ),
          border:
              Border.all(
            color:
                Colors.black12,
          ),
        ),
        child:
            Row(
          children: [
            Container(
              width:
                  48,
              height:
                  48,
              decoration:
                  BoxDecoration(
                color:
                    Colors.green.withValues(
                  alpha:
                      0.10,
                ),
                borderRadius:
                    BorderRadius.circular(
                  14,
                ),
              ),
              child:
                  const Icon(
                Icons.share,
                color:
                    Colors.green,
                size:
                    24,
              ),
            ),

            const SizedBox(
              width:
                  14,
            ),

            const Expanded(
              child:
                  Column(
                crossAxisAlignment:
                    CrossAxisAlignment
                        .start,
                children: [
                  Text(
                    'Partager le PDF',
                    style:
                        TextStyle(
                      fontSize:
                          15,
                      fontWeight:
                          FontWeight.bold,
                      color:
                          texteFonce,
                    ),
                  ),
                  SizedBox(
                    height:
                        5,
                  ),
                  Text(
                    'Partager les transactions sélectionnées avec une autre application.',
                    style:
                        TextStyle(
                      fontSize:
                          12,
                      color:
                          Colors.grey,
                    ),
                  ),
                ],
              ),
            ),

            const Icon(
              Icons.chevron_right,
              color:
                  Colors.grey,
            ),
          ],
        ),
      ),
    );
  }
}