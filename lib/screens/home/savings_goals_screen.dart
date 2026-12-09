import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SavingsGoalsScreen extends StatefulWidget {
  const SavingsGoalsScreen({super.key});

  @override
  State<SavingsGoalsScreen> createState() =>
      _SavingsGoalsScreenState();
}

class _SavingsGoalsScreenState
    extends State<SavingsGoalsScreen> {
  final SupabaseClient _supabase =
      Supabase.instance.client;

  static const Color bleuPrincipal =
      Color(0xFF3B82F6);

  static const Color bleuFonce =
      Color(0xFF1D4ED8);

  static const Color fond =
      Color(0xFFF8FAFC);

  static const Color texteFonce =
      Color(0xFF0F172A);

  bool _isLoading = true;

  List<Map<String, dynamic>> _goals = [];

  @override
  void initState() {
    super.initState();
    _chargerObjectifs();
  }

  // ============================================================
  // CHARGER LES OBJECTIFS
  // ============================================================

  Future<void> _chargerObjectifs() async {
    final userId =
        _supabase.auth.currentUser?.id;

    if (userId == null) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
      return;
    }

    try {
      final response = await _supabase
          .from('savings_goals')
          .select()
          .eq('user_id', userId)
          .order(
            'created_at',
            ascending: false,
          );

      if (!mounted) return;

      setState(() {
        _goals =
            List<Map<String, dynamic>>.from(
          response,
        );

        _isLoading = false;
      });
    } catch (e) {
      debugPrint(
        'Erreur chargement objectifs : $e',
      );

      if (!mounted) return;

      setState(() {
        _isLoading = false;
      });

      _afficherMessage(
        'Impossible de charger les objectifs.',
        erreur: true,
      );
    }
  }

  // ============================================================
  // SOLDE D'UN OBJECTIF
  // ============================================================

  Future<double> _getGoalBalance(
    String goalId,
  ) async {
    try {
      final response = await _supabase
          .from('savings_goal_transactions')
          .select('amount, type')
          .eq('goal_id', goalId);

      double balance = 0;

      for (final item in response) {
        final amount =
            double.tryParse(
                  item['amount'].toString(),
                ) ??
                0;

        final type =
            item['type']?.toString();

        if (type == 'contribution') {
          balance += amount;
        } else if (type == 'withdrawal') {
          balance -= amount;
        }
      }

      return balance;
    } catch (e) {
      debugPrint(
        'Erreur calcul objectif : $e',
      );

      return 0;
    }
  }

  // ============================================================
  // CREER
  // ============================================================

  Future<void> _creerObjectif() async {
    await _afficherFormulaireObjectif();
  }

  // ============================================================
  // MODIFIER
  // ============================================================

  Future<void> _modifierObjectif(
    Map<String, dynamic> goal,
  ) async {
    await _afficherFormulaireObjectif(
      goal: goal,
    );
  }

  // ============================================================
  // SUPPRIMER
  // ============================================================

  Future<void> _supprimerObjectif(
    Map<String, dynamic> goal,
  ) async {
    final nom =
        goal['name']?.toString() ??
            'cet objectif';

    final confirmation =
        await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text(
            'Supprimer l’objectif',
          ),
          content: Text(
            'Voulez-vous vraiment supprimer "$nom" ?\n\n'
            'Tous les mouvements associés à cet objectif seront également supprimés.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(
                  context,
                  false,
                );
              },
              child: const Text(
                'Annuler',
              ),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(
                  context,
                  true,
                );
              },
              style:
                  ElevatedButton.styleFrom(
                backgroundColor:
                    Colors.red,
                foregroundColor:
                    Colors.white,
              ),
              child: const Text(
                'Supprimer',
              ),
            ),
          ],
        );
      },
    );

    if (confirmation != true) {
      return;
    }

    try {
      await _supabase
          .from('savings_goals')
          .delete()
          .eq(
            'id',
            goal['id'],
          );

      if (!mounted) return;

      _afficherMessage(
        'Objectif supprimé.',
      );

      await _chargerObjectifs();
    } catch (e) {
      debugPrint(
        'Erreur suppression objectif : $e',
      );

      _afficherMessage(
        'Impossible de supprimer l’objectif.',
        erreur: true,
      );
    }
  }

  // ============================================================
  // FORMULAIRE CREATION / MODIFICATION
  // ============================================================

  Future<void> _afficherFormulaireObjectif({
    Map<String, dynamic>? goal,
  }) async {
    final bool modification =
        goal != null;

    final nameController =
        TextEditingController(
      text: modification
          ? goal['name']?.toString() ?? ''
          : '',
    );

    final amountController =
        TextEditingController(
      text: modification
          ? goal['target_amount']
                  ?.toString() ??
              ''
          : '',
    );

    DateTime? deadline;

    if (modification &&
        goal['deadline'] != null) {
      try {
        deadline =
            DateTime.parse(
          goal['deadline'].toString(),
        );
      } catch (_) {
        deadline = null;
      }
    }

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return StatefulBuilder(
          builder: (
            context,
            setModalState,
          ) {
            return Padding(
              padding:
                  EdgeInsets.only(
                bottom:
                    MediaQuery.of(
                      context,
                    ).viewInsets.bottom,
              ),
              child: Container(
                padding:
                    const EdgeInsets.all(
                  24,
                ),
                decoration:
                    const BoxDecoration(
                  color: Colors.white,
                  borderRadius:
                      BorderRadius.vertical(
                    top: Radius.circular(
                      28,
                    ),
                  ),
                ),
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment
                            .start,
                    children: [
                      Text(
                        modification
                            ? 'Modifier l’objectif'
                            : 'Nouvel objectif',
                        style:
                            const TextStyle(
                          fontSize: 22,
                          fontWeight:
                              FontWeight.bold,
                          color:
                              texteFonce,
                        ),
                      ),

                      const SizedBox(
                        height: 24,
                      ),

                      const Text(
                        'Nom de l’objectif',
                        style:
                            TextStyle(
                          fontWeight:
                              FontWeight.w600,
                        ),
                      ),

                      const SizedBox(
                        height: 8,
                      ),

                      TextField(
                        controller:
                            nameController,
                        decoration:
                            InputDecoration(
                          hintText:
                              'Ex : Acheter un ordinateur',
                          prefixIcon:
                              const Icon(
                            Icons
                                .track_changes,
                          ),
                          border:
                              OutlineInputBorder(
                            borderRadius:
                                BorderRadius
                                    .circular(
                              14,
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(
                        height: 18,
                      ),

                      const Text(
                        'Montant cible',
                        style:
                            TextStyle(
                          fontWeight:
                              FontWeight.w600,
                        ),
                      ),

                      const SizedBox(
                        height: 8,
                      ),

                      TextField(
                        controller:
                            amountController,
                        keyboardType:
                            const TextInputType
                                .numberWithOptions(
                          decimal: true,
                        ),
                        decoration:
                            InputDecoration(
                          hintText:
                              'Ex : 500000',
                          suffixText:
                              'FCFA',
                          prefixIcon:
                              const Icon(
                            Icons
                                .account_balance_wallet,
                          ),
                          border:
                              OutlineInputBorder(
                            borderRadius:
                                BorderRadius
                                    .circular(
                              14,
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(
                        height: 18,
                      ),

                      const Text(
                        'Date limite',
                        style:
                            TextStyle(
                          fontWeight:
                              FontWeight.w600,
                        ),
                      ),

                      const SizedBox(
                        height: 8,
                      ),

                      InkWell(
                        onTap: () async {
                          final selected =
                              await showDatePicker(
                            context:
                                context,
                            initialDate:
                                deadline ??
                                    DateTime.now(),
                            firstDate:
                                DateTime.now(),
                            lastDate:
                                DateTime(
                              2100,
                            ),
                          );

                          if (selected !=
                              null) {
                            setModalState(() {
                              deadline =
                                  selected;
                            });
                          }
                        },
                        child: Container(
                          width:
                              double.infinity,
                          padding:
                              const EdgeInsets
                                  .symmetric(
                            horizontal:
                                16,
                            vertical:
                                16,
                          ),
                          decoration:
                              BoxDecoration(
                            border:
                                Border.all(
                              color:
                                  Colors.black12,
                            ),
                            borderRadius:
                                BorderRadius
                                    .circular(
                              14,
                            ),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons
                                    .calendar_month,
                                color:
                                    Colors.black54,
                              ),
                              const SizedBox(
                                width: 12,
                              ),
                              Text(
                                deadline ==
                                        null
                                    ? 'Aucune date'
                                    : '${deadline!.day.toString().padLeft(2, '0')}/'
                                      '${deadline!.month.toString().padLeft(2, '0')}/'
                                      '${deadline!.year}',
                              ),
                            ],
                          ),
                        ),
                      ),

                      const SizedBox(
                        height: 28,
                      ),

                      SizedBox(
                        width:
                            double.infinity,
                        height: 52,
                        child:
                            ElevatedButton(
                          onPressed: () async {
                            final name =
                                nameController
                                    .text
                                    .trim();

                            final amount =
                                double.tryParse(
                              amountController
                                  .text
                                  .trim()
                                  .replaceAll(
                                    ',',
                                    '.',
                                  ),
                            );

                            if (name.isEmpty) {
                              _afficherMessage(
                                'Veuillez entrer un nom.',
                                erreur:
                                    true,
                              );
                              return;
                            }

                            if (amount ==
                                    null ||
                                amount <= 0) {
                              _afficherMessage(
                                'Veuillez entrer un montant valide.',
                                erreur:
                                    true,
                              );
                              return;
                            }

                            try {
                              if (modification) {
                                await _supabase
                                    .from(
                                      'savings_goals',
                                    )
                                    .update({
                                  'name':
                                      name,
                                  'target_amount':
                                      amount,
                                  'deadline':
                                      deadline
                                          ?.toIso8601String()
                                          .split(
                                            'T',
                                          )
                                          .first,
                                }).eq(
                                  'id',
                                  goal['id'],
                                );
                              } else {
                                final userId =
                                    _supabase
                                        .auth
                                        .currentUser
                                        ?.id;

                                if (userId ==
                                    null) {
                                  throw Exception(
                                    'Utilisateur non connecté',
                                  );
                                }

                                await _supabase
                                    .from(
                                      'savings_goals',
                                    )
                                    .insert({
                                  'user_id':
                                      userId,
                                  'name':
                                      name,
                                  'target_amount':
                                      amount,
                                  'deadline':
                                      deadline
                                          ?.toIso8601String()
                                          .split(
                                            'T',
                                          )
                                          .first,
                                });
                              }

                              if (!mounted) {
                                return;
                              }

                              Navigator.pop(
                                context,
                              );

                              _afficherMessage(
                                modification
                                    ? 'Objectif modifié.'
                                    : 'Objectif créé.',
                              );

                              await _chargerObjectifs();
                            } catch (e) {
                              debugPrint(
                                'Erreur sauvegarde objectif : $e',
                              );

                              _afficherMessage(
                                'Impossible d’enregistrer l’objectif.',
                                erreur:
                                    true,
                              );
                            }
                          },
                          style:
                              ElevatedButton
                                  .styleFrom(
                            backgroundColor:
                                bleuPrincipal,
                            foregroundColor:
                                Colors.white,
                            shape:
                                RoundedRectangleBorder(
                              borderRadius:
                                  BorderRadius.circular(
                                14,
                              ),
                            ),
                          ),
                          child: Text(
                            modification
                                ? 'Enregistrer les modifications'
                                : 'Créer l’objectif',
                            style:
                                const TextStyle(
                              fontSize: 15,
                              fontWeight:
                                  FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );

    nameController.dispose();
    amountController.dispose();
  }

  // ============================================================
  // ÉPARGNER
  // ============================================================

  Future<void> _epargner(
    Map<String, dynamic> goal,
  ) async {
    final amountController =
        TextEditingController();

    final notesController =
        TextEditingController();

    final result =
        await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(
            'Épargner pour ${goal['name']}',
          ),
          content: Column(
            mainAxisSize:
                MainAxisSize.min,
            children: [
              TextField(
                controller:
                    amountController,
                keyboardType:
                    const TextInputType
                        .numberWithOptions(
                  decimal: true,
                ),
                decoration:
                    const InputDecoration(
                  labelText:
                      'Montant',
                  suffixText:
                      'FCFA',
                ),
              ),
              const SizedBox(
                height: 12,
              ),
              TextField(
                controller:
                    notesController,
                maxLines: 2,
                decoration:
                    const InputDecoration(
                  labelText:
                      'Note (facultatif)',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () =>
                  Navigator.pop(
                context,
                false,
              ),
              child:
                  const Text(
                'Annuler',
              ),
            ),
            ElevatedButton(
              onPressed: () async {
                final amount =
                    double.tryParse(
                  amountController
                      .text
                      .trim()
                      .replaceAll(
                        ',',
                        '.',
                      ),
                );

                if (amount == null ||
                    amount <= 0) {
                  _afficherMessage(
                    'Montant invalide.',
                    erreur:
                        true,
                  );
                  return;
                }

                try {
                  await _supabase.rpc(
                    'contribute_to_savings_goal',
                    params: {
                      'p_goal_id':
                          goal['id'],
                      'p_amount':
                          amount,
                      'p_notes':
                          notesController
                              .text
                              .trim()
                              .isEmpty
                          ? null
                          : notesController
                              .text
                              .trim(),
                    },
                  );

                  if (!mounted) return;

                  Navigator.pop(
                    context,
                    true,
                  );
                } catch (e) {
                  debugPrint(
                    'Erreur épargne : $e',
                  );

                  _afficherMessage(
                    e
                        .toString()
                        .replaceFirst(
                          'Exception: ',
                          '',
                        ),
                    erreur:
                        true,
                  );
                }
              },
              style:
                  ElevatedButton
                      .styleFrom(
                backgroundColor:
                    bleuPrincipal,
                foregroundColor:
                    Colors.white,
              ),
              child:
                  const Text(
                'Épargner',
              ),
            ),
          ],
        );
      },
    );

    amountController.dispose();
    notesController.dispose();

    if (result == true &&
        mounted) {
      await _chargerObjectifs();

      _afficherMessage(
        'Épargne ajoutée avec succès.',
      );
    }
  }

  // ============================================================
  // RETIRER
  // ============================================================

  Future<void> _retirer(
    Map<String, dynamic> goal,
  ) async {
    final balance =
        await _getGoalBalance(
      goal['id'].toString(),
    );

    if (!mounted) return;

    if (balance <= 0) {
      _afficherMessage(
        'Cet objectif ne contient aucune épargne.',
        erreur: true,
      );
      return;
    }

    final amountController =
        TextEditingController();

    final notesController =
        TextEditingController();

    final result =
        await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(
            'Retirer de ${goal['name']}',
          ),
          content: Column(
            mainAxisSize:
                MainAxisSize.min,
            children: [
              Align(
                alignment:
                    Alignment.centerLeft,
                child: Text(
                  'Disponible : ${_formatMoney(balance)}',
                  style:
                      const TextStyle(
                    fontWeight:
                        FontWeight.bold,
                    color:
                        bleuPrincipal,
                  ),
                ),
              ),
              const SizedBox(
                height: 12,
              ),
              TextField(
                controller:
                    amountController,
                keyboardType:
                    const TextInputType
                        .numberWithOptions(
                  decimal: true,
                ),
                decoration:
                    const InputDecoration(
                  labelText:
                      'Montant',
                  suffixText:
                      'FCFA',
                ),
              ),
              const SizedBox(
                height: 12,
              ),
              TextField(
                controller:
                    notesController,
                maxLines: 2,
                decoration:
                    const InputDecoration(
                  labelText:
                      'Note (facultatif)',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () =>
                  Navigator.pop(
                context,
                false,
              ),
              child:
                  const Text(
                'Annuler',
              ),
            ),
            ElevatedButton(
              onPressed: () async {
                final amount =
                    double.tryParse(
                  amountController
                      .text
                      .trim()
                      .replaceAll(
                        ',',
                        '.',
                      ),
                );

                if (amount == null ||
                    amount <= 0) {
                  _afficherMessage(
                    'Montant invalide.',
                    erreur:
                        true,
                  );
                  return;
                }

                if (amount >
                    balance) {
                  _afficherMessage(
                    'Montant supérieur à l’épargne disponible.',
                    erreur:
                        true,
                  );
                  return;
                }

                try {
                  await _supabase.rpc(
                    'withdraw_from_savings_goal',
                    params: {
                      'p_goal_id':
                          goal['id'],
                      'p_amount':
                          amount,
                      'p_notes':
                          notesController
                              .text
                              .trim()
                              .isEmpty
                          ? null
                          : notesController
                              .text
                              .trim(),
                    },
                  );

                  if (!mounted) return;

                  Navigator.pop(
                    context,
                    true,
                  );
                } catch (e) {
                  debugPrint(
                    'Erreur retrait : $e',
                  );

                  _afficherMessage(
                    e
                        .toString()
                        .replaceFirst(
                          'Exception: ',
                          '',
                        ),
                    erreur:
                        true,
                  );
                }
              },
              style:
                  ElevatedButton
                      .styleFrom(
                backgroundColor:
                    Colors.orange,
                foregroundColor:
                    Colors.white,
              ),
              child:
                  const Text(
                'Retirer',
              ),
            ),
          ],
        );
      },
    );

    amountController.dispose();
    notesController.dispose();

    if (result == true &&
        mounted) {
      await _chargerObjectifs();

      _afficherMessage(
        'Retrait effectué avec succès.',
      );
    }
  }

  // ============================================================
  // HISTORIQUE
  // ============================================================

  Future<void> _afficherHistorique(
    Map<String, dynamic> goal,
  ) async {
    try {
      final response =
          await _supabase
              .from(
                'savings_goal_transactions',
              )
              .select(
                'id, amount, type, notes, created_at',
              )
              .eq(
                'goal_id',
                goal['id'],
              )
              .order(
                'created_at',
                ascending: false,
              );

      if (!mounted) return;

      final movements =
          List<Map<String, dynamic>>.from(
        response,
      );

      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor:
            Colors.transparent,
        builder: (context) {
          return Container(
            height:
                MediaQuery.of(
                      context,
                    ).size.height *
                    0.75,
            decoration:
                const BoxDecoration(
              color: Colors.white,
              borderRadius:
                  BorderRadius.vertical(
                top: Radius.circular(
                  28,
                ),
              ),
            ),
            child: Column(
              children: [
                const SizedBox(
                  height: 16,
                ),
                Container(
                  width: 45,
                  height: 5,
                  decoration:
                      BoxDecoration(
                    color:
                        Colors.black12,
                    borderRadius:
                        BorderRadius
                            .circular(
                      10,
                    ),
                  ),
                ),
                const SizedBox(
                  height: 20,
                ),
                Padding(
                  padding:
                      const EdgeInsets
                          .symmetric(
                    horizontal: 20,
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.history,
                        color:
                            bleuPrincipal,
                      ),
                      const SizedBox(
                        width: 10,
                      ),
                      Expanded(
                        child: Text(
                          'Historique - ${goal['name']}',
                          style:
                              const TextStyle(
                            fontSize: 18,
                            fontWeight:
                                FontWeight.bold,
                            color:
                                texteFonce,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(
                  height: 16,
                ),
                Expanded(
                  child: movements
                          .isEmpty
                      ? const Center(
                          child: Text(
                            'Aucun mouvement.',
                            style:
                                TextStyle(
                              color:
                                  Colors.grey,
                            ),
                          ),
                        )
                      : ListView.builder(
                          padding:
                              const EdgeInsets
                                  .all(
                            20,
                          ),
                          itemCount:
                              movements
                                  .length,
                          itemBuilder:
                              (
                            context,
                            index,
                          ) {
                            final item =
                                movements[
                                    index];

                            final amount =
                                double.tryParse(
                                      item[
                                              'amount']
                                          .toString(),
                                    ) ??
                                    0;

                            final type =
                                item[
                                        'type']
                                    ?.toString();

                            final contribution =
                                type ==
                                    'contribution';

                            DateTime?
                                date;

                            try {
                              date =
                                  DateTime.parse(
                                item[
                                        'created_at']
                                    .toString(),
                              );
                            } catch (_) {}

                            final dateText =
                                date ==
                                        null
                                    ? ''
                                    : '${date.day.toString().padLeft(2, '0')}/'
                                      '${date.month.toString().padLeft(2, '0')}/'
                                      '${date.year}';

                            return Container(
                              margin:
                                  const EdgeInsets
                                      .only(
                                bottom:
                                    10,
                              ),
                              padding:
                                  const EdgeInsets
                                      .all(
                                15,
                              ),
                              decoration:
                                  BoxDecoration(
                                color:
                                    Colors.grey.shade50,
                                borderRadius:
                                    BorderRadius
                                        .circular(
                                  14,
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
                                    padding:
                                        const EdgeInsets.all(
                                      9,
                                    ),
                                    decoration:
                                        BoxDecoration(
                                      color:
                                          contribution
                                              ? Colors.green.withOpacity(
                                                  0.1,
                                                )
                                              : Colors.orange.withOpacity(
                                                  0.1,
                                                ),
                                      shape:
                                          BoxShape.circle,
                                    ),
                                    child:
                                        Icon(
                                      contribution
                                          ? Icons
                                              .arrow_downward
                                          : Icons
                                              .arrow_upward,
                                      color:
                                          contribution
                                              ? Colors.green
                                              : Colors.orange,
                                    ),
                                  ),
                                  const SizedBox(
                                    width:
                                        12,
                                  ),
                                  Expanded(
                                    child:
                                        Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          contribution
                                              ? 'Épargne'
                                              : 'Retrait',
                                          style:
                                              const TextStyle(
                                            fontWeight:
                                                FontWeight.bold,
                                          ),
                                        ),
                                        if (item[
                                                    'notes'] !=
                                                null &&
                                            item[
                                                    'notes']
                                                .toString()
                                                .trim()
                                                .isNotEmpty)
                                          Padding(
                                            padding:
                                                const EdgeInsets.only(
                                              top:
                                                  3,
                                            ),
                                            child:
                                                Text(
                                              item[
                                                      'notes']
                                                  .toString(),
                                              maxLines:
                                                  2,
                                              overflow:
                                                  TextOverflow.ellipsis,
                                              style:
                                                  const TextStyle(
                                                color:
                                                    Colors.grey,
                                                fontSize:
                                                    12,
                                              ),
                                            ),
                                          ),
                                        if (dateText
                                            .isNotEmpty)
                                          Padding(
                                            padding:
                                                const EdgeInsets.only(
                                              top:
                                                  3,
                                            ),
                                            child:
                                                Text(
                                              dateText,
                                              style:
                                                  const TextStyle(
                                                color:
                                                    Colors.grey,
                                                fontSize:
                                                    11,
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                  Text(
                                    '${contribution ? '+' : '-'}${_formatMoney(amount)}',
                                    style:
                                        TextStyle(
                                      fontWeight:
                                          FontWeight.bold,
                                      color:
                                          contribution
                                              ? Colors.green
                                              : Colors.orange,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
          );
        },
      );
    } catch (e) {
      debugPrint(
        'Erreur historique : $e',
      );

      _afficherMessage(
        'Impossible de charger l’historique.',
        erreur: true,
      );
    }
  }

  // ============================================================
  // MENU OBJECTIF
  // ============================================================

  void _ouvrirMenuObjectif(
    String value,
    Map<String, dynamic> goal,
  ) {
    switch (value) {
      case 'contribute':
        _epargner(goal);
        break;

      case 'withdraw':
        _retirer(goal);
        break;

      case 'history':
        _afficherHistorique(goal);
        break;

      case 'edit':
        _modifierObjectif(goal);
        break;

      case 'delete':
        _supprimerObjectif(goal);
        break;
    }
  }

  // ============================================================
  // MESSAGE
  // ============================================================

  void _afficherMessage(
    String message, {
    bool erreur = false,
  }) {
    if (!mounted) return;

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor:
            erreur
                ? Colors.red
                : Colors.green,
      ),
    );
  }

  // ============================================================
  // FORMAT
  // ============================================================

  String _formatMoney(
    double amount,
  ) {
    return '${amount.toInt()} FCFA';
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(
    BuildContext context,
  ) {
    return Scaffold(
      backgroundColor:
          const Color(0xFF1E293B),
      body: SafeArea(
        child: Center(
          child: Container(
            constraints:
                const BoxConstraints(
              maxWidth: 420,
            ),
            color: fond,
            child: Scaffold(
              backgroundColor:
                  Colors.transparent,
              appBar: AppBar(
                backgroundColor:
                    Colors.white,
                elevation: 0,
                centerTitle: true,
                title: const Text(
                  'Objectifs d’épargne',
                  style: TextStyle(
                    color:
                        texteFonce,
                    fontWeight:
                        FontWeight.bold,
                  ),
                ),
              ),
              body: _isLoading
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
                          _chargerObjectifs,
                      child:
                          SingleChildScrollView(
                        physics:
                            const AlwaysScrollableScrollPhysics(),
                        padding:
                            const EdgeInsets
                                .all(
                          20,
                        ),
                        child: Column(
                          crossAxisAlignment:
                              CrossAxisAlignment
                                  .start,
                          children: [
                            _buildObjectifGlobal(),

                            const SizedBox(
                              height: 28,
                            ),

                            _buildSectionTitle(
                              'Mes objectifs',
                            ),

                            const SizedBox(
                              height: 16,
                            ),

                            if (_goals.isEmpty)
                              _buildAucunObjectif()
                            else
                              Column(
                                children:
                                    _goals
                                        .map(
                                  (
                                    goal,
                                  ) {
                                    return _buildGoalCard(
                                      goal,
                                    );
                                  },
                                ).toList(),
                              ),

                            const SizedBox(
                              height: 24,
                            ),

                            _buildBoutonAjouter(),

                            const SizedBox(
                              height: 30,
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
  // OBJECTIF GLOBAL
  // ============================================================

  Widget _buildObjectifGlobal() {
    if (_goals.isEmpty) {
      return Container(
        width: double.infinity,
        padding:
            const EdgeInsets.all(24),
        decoration:
            BoxDecoration(
          gradient:
              const LinearGradient(
            colors: [
              bleuPrincipal,
              bleuFonce,
            ],
            begin:
                Alignment.topLeft,
            end:
                Alignment.bottomRight,
          ),
          borderRadius:
              BorderRadius.circular(24),
        ),
        child: const Column(
          crossAxisAlignment:
              CrossAxisAlignment.start,
          children: [
            Text(
              'OBJECTIF GLOBAL',
              style: TextStyle(
                color:
                    Colors.white70,
                fontSize: 12,
                fontWeight:
                    FontWeight.w600,
                letterSpacing: 1,
              ),
            ),
            SizedBox(
              height: 10,
            ),
            Text(
              '0 FCFA',
              style: TextStyle(
                color:
                    Colors.white,
                fontSize: 28,
                fontWeight:
                    FontWeight.bold,
              ),
            ),
            SizedBox(
              height: 8,
            ),
            Text(
              'Aucun objectif défini',
              style: TextStyle(
                color:
                    Colors.white70,
                fontSize: 13,
              ),
            ),
          ],
        ),
      );
    }

    return FutureBuilder<
        List<double>>(
      future: Future.wait(
        _goals.map(
          (goal) async {
            return _getGoalBalance(
              goal['id'].toString(),
            );
          },
        ),
      ),
      builder: (
        context,
        snapshot,
      ) {
        if (!snapshot.hasData) {
          return Container(
            width: double.infinity,
            height: 150,
            decoration:
                BoxDecoration(
              gradient:
                  const LinearGradient(
                colors: [
                  bleuPrincipal,
                  bleuFonce,
                ],
              ),
              borderRadius:
                  BorderRadius.circular(
                24,
              ),
            ),
            child:
                const Center(
              child:
                  CircularProgressIndicator(
                color:
                    Colors.white,
              ),
            ),
          );
        }

        final balances =
            snapshot.data!;

        double totalCible = 0;
        double totalEpargne = 0;

        for (int i = 0;
            i < _goals.length;
            i++) {
          totalCible +=
              double.tryParse(
                    _goals[i][
                            'target_amount']
                        .toString(),
                  ) ??
                  0;

          totalEpargne +=
              balances[i];
        }

        double progress =
            totalCible > 0
                ? totalEpargne /
                    totalCible
                : 0;

        if (progress > 1) {
          progress = 1;
        }

        return Container(
          width: double.infinity,
          padding:
              const EdgeInsets.all(24),
          decoration:
              BoxDecoration(
            gradient:
                const LinearGradient(
              colors: [
                bleuPrincipal,
                bleuFonce,
              ],
              begin:
                  Alignment.topLeft,
              end:
                  Alignment.bottomRight,
            ),
            borderRadius:
                BorderRadius.circular(
              24,
            ),
          ),
          child: Column(
            crossAxisAlignment:
                CrossAxisAlignment
                    .start,
            children: [
              const Text(
                'OBJECTIF GLOBAL',
                style: TextStyle(
                  color:
                      Colors.white70,
                  fontSize: 12,
                  fontWeight:
                      FontWeight.w600,
                  letterSpacing: 1,
                ),
              ),

              const SizedBox(
                height: 8,
              ),

              Text(
                _formatMoney(
                  totalEpargne,
                ),
                style:
                    const TextStyle(
                  color:
                      Colors.white,
                  fontSize: 30,
                  fontWeight:
                      FontWeight.bold,
                ),
              ),

              const SizedBox(
                height: 4,
              ),

              Text(
                'sur ${_formatMoney(totalCible)}',
                style:
                    const TextStyle(
                  color:
                      Colors.white70,
                  fontSize: 13,
                ),
              ),

              const SizedBox(
                height: 20,
              ),

              ClipRRect(
                borderRadius:
                    BorderRadius.circular(
                  10,
                ),
                child:
                    LinearProgressIndicator(
                  value:
                      progress,
                  minHeight: 8,
                  backgroundColor:
                      Colors.white24,
                  valueColor:
                      const AlwaysStoppedAnimation<
                          Color>(
                    Colors.white,
                  ),
                ),
              ),

              const SizedBox(
                height: 8,
              ),

              Text(
                '${(progress * 100).toInt()}% de progression',
                style:
                    const TextStyle(
                  color:
                      Colors.white70,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // ============================================================
  // TITRE
  // ============================================================

  Widget _buildSectionTitle(
    String title,
  ) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 19,
        fontWeight:
            FontWeight.bold,
        color: texteFonce,
      ),
    );
  }

  // ============================================================
  // AUCUN OBJECTIF
  // ============================================================

  Widget _buildAucunObjectif() {
    return Container(
      width: double.infinity,
      padding:
          const EdgeInsets.all(24),
      decoration:
          BoxDecoration(
        color: Colors.white,
        borderRadius:
            BorderRadius.circular(
          18,
        ),
      ),
      child: Column(
        children: [
          Icon(
            Icons.track_changes,
            size: 50,
            color:
                Colors.grey.shade400,
          ),
          const SizedBox(
            height: 12,
          ),
          const Text(
            'Aucun objectif',
            style: TextStyle(
              fontSize: 16,
              fontWeight:
                  FontWeight.bold,
            ),
          ),
          const SizedBox(
            height: 6,
          ),
          const Text(
            'Crée ton premier objectif d’épargne.',
            textAlign:
                TextAlign.center,
            style: TextStyle(
              color: Colors.grey,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // CARTE OBJECTIF
  // ============================================================

  Widget _buildGoalCard(
    Map<String, dynamic> goal,
  ) {
    final target =
        double.tryParse(
              goal['target_amount']
                  .toString(),
            ) ??
            0;

    return FutureBuilder<double>(
      future: _getGoalBalance(
        goal['id'].toString(),
      ),
      builder: (
        context,
        snapshot,
      ) {
        final balance =
            snapshot.data ?? 0;

        double progress =
            target > 0
                ? balance / target
                : 0;

        if (progress > 1) {
          progress = 1;
        }

        return Container(
          width: double.infinity,
          margin:
              const EdgeInsets.only(
            bottom: 14,
          ),
          padding:
              const EdgeInsets.all(18),
          decoration:
              BoxDecoration(
            color: Colors.white,
            borderRadius:
                BorderRadius.circular(
              18,
            ),
            border: Border.all(
              color:
                  Colors.black12,
            ),
          ),
          child: Column(
            crossAxisAlignment:
                CrossAxisAlignment
                    .start,
            children: [
              Row(
                children: [
                  Container(
                    padding:
                        const EdgeInsets
                            .all(
                      10,
                    ),
                    decoration:
                        BoxDecoration(
                      color:
                          bleuPrincipal
                              .withOpacity(
                        0.1,
                      ),
                      shape:
                          BoxShape.circle,
                    ),
                    child:
                        const Icon(
                      Icons
                          .track_changes,
                      color:
                          bleuPrincipal,
                    ),
                  ),

                  const SizedBox(
                    width: 12,
                  ),

                  Expanded(
                    child: Text(
                      goal['name']
                              ?.toString() ??
                          'Objectif',
                      maxLines: 1,
                      overflow:
                          TextOverflow
                              .ellipsis,
                      style:
                          const TextStyle(
                        fontSize: 16,
                        fontWeight:
                            FontWeight.bold,
                        color:
                            texteFonce,
                      ),
                    ),
                  ),

                  PopupMenuButton<
                      String>(
                    onSelected:
                        (value) {
                      _ouvrirMenuObjectif(
                        value,
                        goal,
                      );
                    },
                    itemBuilder:
                        (context) =>
                            const [
                      PopupMenuItem(
                        value:
                            'contribute',
                        child: Row(
                          children: [
                            Icon(
                              Icons
                                  .savings,
                              color:
                                  Colors.green,
                              size: 18,
                            ),
                            SizedBox(
                              width: 8,
                            ),
                            Text(
                              'Épargner',
                            ),
                          ],
                        ),
                      ),
                      PopupMenuItem(
                        value:
                            'withdraw',
                        child: Row(
                          children: [
                            Icon(
                              Icons
                                  .payments,
                              color:
                                  Colors.orange,
                              size: 18,
                            ),
                            SizedBox(
                              width: 8,
                            ),
                            Text(
                              'Retirer',
                            ),
                          ],
                        ),
                      ),
                      PopupMenuItem(
                        value:
                            'history',
                        child: Row(
                          children: [
                            Icon(
                              Icons
                                  .history,
                              size: 18,
                            ),
                            SizedBox(
                              width: 8,
                            ),
                            Text(
                              'Historique',
                            ),
                          ],
                        ),
                      ),
                      PopupMenuDivider(),
                      PopupMenuItem(
                        value:
                            'edit',
                        child: Row(
                          children: [
                            Icon(
                              Icons.edit,
                              size: 18,
                            ),
                            SizedBox(
                              width: 8,
                            ),
                            Text(
                              'Modifier',
                            ),
                          ],
                        ),
                      ),
                      PopupMenuItem(
                        value:
                            'delete',
                        child: Row(
                          children: [
                            Icon(
                              Icons.delete,
                              color:
                                  Colors.red,
                              size: 18,
                            ),
                            SizedBox(
                              width: 8,
                            ),
                            Text(
                              'Supprimer',
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),

              const SizedBox(
                height: 18,
              ),

              Row(
                mainAxisAlignment:
                    MainAxisAlignment
                        .spaceBetween,
                children: [
                  Text(
                    _formatMoney(
                      balance,
                    ),
                    style:
                        const TextStyle(
                      fontWeight:
                          FontWeight.bold,
                      color:
                          bleuPrincipal,
                    ),
                  ),
                  Text(
                    _formatMoney(
                      target,
                    ),
                    style:
                        const TextStyle(
                      fontSize: 12,
                      color:
                          Colors.grey,
                    ),
                  ),
                ],
              ),

              const SizedBox(
                height: 8,
              ),

              ClipRRect(
                borderRadius:
                    BorderRadius.circular(
                  8,
                ),
                child:
                    LinearProgressIndicator(
                  value:
                      progress,
                  minHeight: 7,
                  backgroundColor:
                      Colors.black12,
                  valueColor:
                      const AlwaysStoppedAnimation<
                          Color>(
                    bleuPrincipal,
                  ),
                ),
              ),

              const SizedBox(
                height: 8,
              ),

              Row(
                mainAxisAlignment:
                    MainAxisAlignment
                        .spaceBetween,
                children: [
                  Text(
                    '${(progress * 100).toInt()}%',
                    style:
                        const TextStyle(
                      fontSize: 12,
                      color:
                          Colors.grey,
                    ),
                  ),
                  if (goal['deadline'] !=
                      null)
                    Text(
                      'Échéance : ${goal['deadline']}',
                      style:
                          const TextStyle(
                        fontSize: 11,
                        color:
                            Colors.grey,
                      ),
                    ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  // ============================================================
  // BOUTON AJOUTER
  // ============================================================

  Widget _buildBoutonAjouter() {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child:
          ElevatedButton.icon(
        onPressed:
            _creerObjectif,
        icon: const Icon(
          Icons.add,
        ),
        label: const Text(
          'Créer un objectif',
        ),
        style:
            ElevatedButton.styleFrom(
          backgroundColor:
              bleuPrincipal,
          foregroundColor:
              Colors.white,
          shape:
              RoundedRectangleBorder(
            borderRadius:
                BorderRadius.circular(
              14,
            ),
          ),
        ),
      ),
    );
  }
}