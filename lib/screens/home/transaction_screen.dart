import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class TransactionScreen extends StatefulWidget {
  const TransactionScreen({super.key});

  @override
  State<TransactionScreen> createState() => _TransactionScreenState();
}

class _TransactionScreenState extends State<TransactionScreen> {
  final SupabaseClient _supabase = Supabase.instance.client;
  
  // Onglet de filtrage actif ('tout', 'revenu', ou 'depense')
  String _selectedFilter = 'tout'; 
  
  // Contrôleur et variable pour piloter la barre de recherche textuelle
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  // Récupère les transactions de l'utilisateur connecté avec les détails de la catégorie liée
  Future<List<Map<String, dynamic>>> _fetchTransactions() async {
    final userId = _supabase.auth.currentUser?.id;
    
    var query = _supabase
        .from('transactions')
        .select('*, categories(*)')
        .eq('user_id', userId ?? '');

    // Filtre Supabase selon l'onglet cliqué
    if (_selectedFilter != 'tout') {
      query = query.eq('type', _selectedFilter);
    }

    final response = await query.order('date', ascending: false);
    return List<Map<String, dynamic>>.from(response);
  }

  // Associe le texte enregistré en BDD à un composant Icône Flutter propre
  IconData _getIconFromString(String? iconName) {
    switch (iconName?.toLowerCase().trim()) {
      case 'restaurant': case 'alimentation': return Icons.restaurant;
      case 'transport': case 'car': return Icons.directions_car;
      case 'home': case 'logement': return Icons.home;
      case 'bill': case 'facture': return Icons.receipt_long;
      case 'shopping': return Icons.shopping_bag_outlined;
      case 'movie': case 'loisirs': return Icons.local_movies_outlined;
      default: return Icons.shopping_bag_outlined;
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }
  

  @override
  Widget build(BuildContext context) {
    final user = _supabase.auth.currentUser;
    final String monnaie = user?.userMetadata?['currency'] ?? 'FCFA';

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Transactions',
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
                  ),
                  IconButton(
                    icon: const Icon(Icons.filter_list, color: Color(0xFF0F172A)),
                    onPressed: () {},
                  )
                ],
              ),
              const SizedBox(height: 16),

              // --- BARRE DE RECHERCHE EN HAUT ---
              TextField(
                controller: _searchController,
                onChanged: (val) => setState(() => _searchQuery = val.toLowerCase().trim()),
                decoration: InputDecoration(
                  hintText: 'Rechercher une transaction...',
                  prefixIcon: const Icon(Icons.search, color: Colors.black38),
                  filled: true,
                  fillColor: Colors.white,
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Color(0xFF3B82F6), width: 1.5),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // --- ONGLETS FILTRES (Tout, Revenus, Dépenses) ---
              Row(
                children: [
                  _buildFilterTab('Tout', 'tout'),
                  const SizedBox(width: 8),
                  _buildFilterTab('Revenus', 'revenu'),
                  const SizedBox(width: 8),
                  _buildFilterTab('Dépenses', 'depense'),
                ],
              ),
              const SizedBox(height: 24),

              // --- CONTENU PRINCIPAL DYNAMIQUE ---
              Expanded(
                child: FutureBuilder<List<Map<String, dynamic>>>(
                  future: _fetchTransactions(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    var list = snapshot.data ?? [];

                    // Applique le filtrage de la barre de recherche textuelle en local
                    if (_searchQuery.isNotEmpty) {
                      list = list.where((t) {
                        final titre = t['titre']?.toString().toLowerCase() ?? '';
                        return titre.contains(_searchQuery);
                      }).toList();
                    }

                    if (list.isEmpty) {
                      return const Center(
                        child: Text('Aucune transaction trouvée.', style: TextStyle(color: Colors.grey)),
                      );
                    }

                    // Calcul de la somme totale dynamique des lignes affichées
                    double sommeTotaleCalculee = 0;
                    for (final t in list) {
                      final m = double.tryParse(t['montant']?.toString() ?? '0') ?? 0.0;
                      sommeTotaleCalculee += m;
                    }

                    return Column(
                      children: [
                        // Historique défilant
                        Expanded(
                          child: ListView.builder(
                            itemCount: list.length,
                            itemBuilder: (context, index) {
                              final t = list[index];
                              final titre = t['titre'] ?? t['description'] ?? 'Transaction';
                              final type = t['type']?.toString().toLowerCase();
                              final montant = double.tryParse(t['montant']?.toString() ?? '0') ?? 0.0;
                              final dateRaw = t['date']?.toString() ?? '';
                              
                              final categoryData = t['categories'] as Map<String, dynamic>?;
                              final String nomCategorie = categoryData?['nom'] ?? 'Général';
                              final String textIcone = categoryData?['icon'] ?? '';

                              final isRevenu = type == 'revenu';
                              final colorMontant = isRevenu ? Colors.green : Colors.red;
                              final prefix = isRevenu ? '+' : '-';

                              return Card(
                                color: Colors.white,
                                elevation: 0,
                                margin: const EdgeInsets.only(bottom: 12),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  side: const BorderSide(color: Color(0xFFF1F5F9)),
                                ),
                                child: ListTile(
                                  onTap: () => _ouvrirDetailTransaction(t, nomCategorie, monnaie),
                                  leading: Container(
                                    padding: const EdgeInsets.all(10),
                                    decoration: const BoxDecoration(
                                      color: Color(0xFFF1F5F9),
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(_getIconFromString(textIcone), size: 20, color: Colors.black54),
                                  ),
                                  title: Text(titre, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                                  subtitle: Text('$dateRaw - $nomCategorie', style: const TextStyle(color: Colors.grey, fontSize: 12)),
                                  trailing: Text(
                                    '$prefix${montant.toInt()} $monnaie',
                                    style: TextStyle(color: colorMontant, fontWeight: FontWeight.bold, fontSize: 14),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                        
                        // --- EN-BAS : BARRE DE TOTALISATION DYNAMIQUE ---
                        Container(
                          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
                          decoration: const BoxDecoration(
                              border: Border(
                                top: BorderSide(
                                  color: Color(0xFFE2E8F0),
                                ),
                              ),
                            ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                '${list.length} transactions',
                                style: const TextStyle(color: Colors.black54, fontWeight: FontWeight.w500, fontSize: 14),
                              ),
                              Text(
                                '${_selectedFilter == 'depense' ? '-' : _selectedFilter == 'revenu' ? '+' : ''}${sommeTotaleCalculee.toInt()} $monnaie',
                                style: TextStyle(
                                  color: _selectedFilter == 'depense' 
                                  ? Colors.red 
                                  : _selectedFilter == 'revenu' 
                                  ? Colors.green 
                                  : const Color(0xFF0F172A),
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Génère visuellement un onglet de filtrage (Tout, Revenus, Dépenses)
  Widget _buildFilterTab(String label, String value) {
    final isSelected = _selectedFilter == value;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _selectedFilter = value),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: isSelected ? const Color(0xFF3B82F6) : Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: isSelected ? Colors.transparent : const Color(0xFFE2E8F0)),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: isSelected ? Colors.white : Colors.black54,
              fontWeight: FontWeight.bold,
              fontSize: 13,
            ),
          ),
        ),
      ),
    );
  }

  /// Ouvre l'interface popup du détail de la transaction au clic (Maquette 2)
  void _ouvrirDetailTransaction(Map<String, dynamic> transaction, String nomCategorie, String monnaie) {
    final type = transaction['type']?.toString().toLowerCase();
    final isRevenu = type == 'revenu';
    final cardColor = isRevenu ? const Color(0xFF10B981) : const Color(0xFFEF4444);
    
    final titre = transaction['titre'] ?? 'Transaction';
    final montant = double.tryParse(transaction['montant']?.toString() ?? '0') ?? 0.0;
    final dateRaw = transaction['date']?.toString() ?? '';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return Container(
          constraints: const BoxConstraints(maxWidth: 420),
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Barre d'actions supérieure (Retour, Éditer, Supprimer)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  TextButton.icon(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.arrow_back_ios, size: 16, color: Colors.black54),
                    label: const Text(
                      'Détail', 
                      style: TextStyle(color: Colors.black87, fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                  ),
                  Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.edit, color: Colors.black54), 
                        onPressed: () {},
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete, color: Colors.redAccent),
                        onPressed: () async {
                          // Action de suppression en BDD
                          await _supabase.from('transactions').delete().eq('id', transaction['id']);
                          if (context.mounted) {
                            Navigator.pop(context);
                            setState(() {}); // Rafraîchit l'écran actuel
                          }
                        },
                      ),
                    ],
                  )
                ],
              ),
              const SizedBox(height: 20),

              // Grand Bloc de Montant Coloré (Maquette 2)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 16),
                decoration: BoxDecoration(
                  color: cardColor,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  children: [
                    Text(
                      type?.toUpperCase() ?? '',
                      style: TextStyle(color: Colors.white.withOpacity(0.7), fontSize: 11, fontWeight: FontWeight.w600, letterSpacing: 1),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${montant.toInt()} $monnaie',
                      style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      titre,
                      style: TextStyle(color: Colors.white.withOpacity(0.9), fontSize: 15),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Liste Descriptive basse
              _buildDetailRow('Date', dateRaw),
              _buildDetailRow('Catégorie', nomCategorie),
              _buildDetailRow('Type', isRevenu ? 'Revenu' : 'Dépense'),
              const SizedBox(height: 12),
            ],
          ),
        );
      },
    );
  }

  /// Construit un alignement de ligne descriptif clé/valeur pour le détail
  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: Colors.black45, fontSize: 14)),
          Text(
            value, 
            style: const TextStyle(color: Color(0xFF0F172A), fontWeight: FontWeight.w600, fontSize: 14),
          ),
        ],
      ),
    );
  }
} // Fin finale de la classe _TransactionScreenState