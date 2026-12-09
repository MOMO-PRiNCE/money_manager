import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AdminGlobalStatisticsScreen
    extends StatefulWidget {
  const AdminGlobalStatisticsScreen({
    super.key,
  });

  @override
  State<AdminGlobalStatisticsScreen> createState() =>
      _AdminGlobalStatisticsScreenState();
}

class _AdminGlobalStatisticsScreenState
    extends State<AdminGlobalStatisticsScreen> {
  final SupabaseClient _supabase =
      Supabase.instance.client;

  // ============================================================
  // COULEURS
  // ============================================================

  static const Color _background =
      Color(0xFF1E293B);

  static const Color _surface =
      Color(0xFFF8FAFC);

  static const Color _blue =
      Color(0xFF3B82F6);

  static const Color _blueDark =
      Color(0xFF1D4ED8);

  static const Color _blueLight =
      Color(0xFF60A5FA);

  static const Color _green =
      Color(0xFF10B981);

  static const Color _red =
      Color(0xFFEF4444);

  static const Color _orange =
      Color(0xFFF59E0B);

  static const Color _purple =
      Color(0xFF8B5CF6);

  static const Color _text =
      Color(0xFF0F172A);

  static const Color _secondary =
      Color(0xFF64748B);

  static const Color _border =
      Color(0xFFE2E8F0);

  // ============================================================
  // ETAT
  // ============================================================

  bool _isLoading = true;

  int _totalUsers = 0;
  int _activeUsers = 0;
  int _suspendedUsers = 0;
  int _totalTransactions = 0;

  int _totalCategories = 0;
  int _totalBudgets = 0;
  int _totalGoals = 0;

  int _newUsersThisMonth = 0;
  int _transactionsThisMonth = 0;

  double _totalIncome = 0;
  double _totalExpense = 0;
  double _totalSavings = 0;

  List<Map<String, dynamic>> _monthly = [];

  // ============================================================
  // INITIALISATION
  // ============================================================

  @override
  void initState() {
    super.initState();

    _loadStatistics();
  }

  // ============================================================
  // CHARGER STATISTIQUES
  // ============================================================

  Future<void> _loadStatistics() async {
    if (!mounted) return;

    setState(() {
      _isLoading = true;
    });

    try {
      final isAdmin =
          await _supabase.rpc('is_admin');

      if (isAdmin != true) {
        throw Exception(
          'Access denied',
        );
      }

      final response =
          await _supabase.rpc(
        'admin_get_global_statistics',
      );

      final data =
          Map<String, dynamic>.from(
        response,
      );

      _totalUsers =
          _toInt(data['total_users']);

      _activeUsers =
          _toInt(data['active_users']);

      _suspendedUsers =
          _toInt(data['suspended_users']);

      _totalTransactions =
          _toInt(
        data['total_transactions'],
      );

      _totalCategories =
          _toInt(
        data['total_categories'],
      );

      _totalBudgets =
          _toInt(
        data['total_budgets'],
      );

      _totalGoals =
          _toInt(
        data['total_goals'],
      );

      _newUsersThisMonth =
          _toInt(
        data['new_users_this_month'],
      );

      _transactionsThisMonth =
          _toInt(
        data['transactions_this_month'],
      );

      _totalIncome =
          _toDouble(
        data['total_income'],
      );

      _totalExpense =
          _toDouble(
        data['total_expense'],
      );

      _totalSavings =
          _toDouble(
        data['total_savings'],
      );

      final monthlyData =
          data['monthly'];

      if (monthlyData is List) {
        _monthly =
            monthlyData
                .map(
                  (item) =>
                      Map<String, dynamic>.from(
                    item,
                  ),
                )
                .toList();
      } else {
        _monthly = [];
      }

      if (!mounted) return;

      setState(() {
        _isLoading = false;
      });
    } catch (error, stackTrace) {
      debugPrint(
        'GLOBAL STATISTICS ERROR: $error',
      );

      debugPrint(
        'STACK TRACE: $stackTrace',
      );

      if (!mounted) return;

      setState(() {
        _isLoading = false;
      });

      _showMessage(
        'Unable to load global statistics.',
        error: true,
      );
    }
  }

  // ============================================================
  // CONVERSION INT
  // ============================================================

  int _toInt(dynamic value) {
    if (value is int) {
      return value;
    }

    return int.tryParse(
          value?.toString() ?? '0',
        ) ??
        0;
  }

  // ============================================================
  // CONVERSION DOUBLE
  // ============================================================

  double _toDouble(dynamic value) {
    if (value is num) {
      return value.toDouble();
    }

    return double.tryParse(
          value?.toString() ?? '0',
        ) ??
        0.0;
  }

  // ============================================================
  // FORMAT ARGENT
  // ============================================================

  String _formatMoney(double value) {
    return '${value.toInt()} XAF';
  }

  // ============================================================
  // MESSAGE
  // ============================================================

  void _showMessage(
    String message, {
    bool error = false,
  }) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
        .hideCurrentSnackBar();

    ScaffoldMessenger.of(context)
        .showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor:
            error ? _red : _green,
        behavior:
            SnackBarBehavior.floating,
      ),
    );
  }

  // ============================================================
  // GRADIENT
  // ============================================================

  LinearGradient get _blueGradient {
    return const LinearGradient(
      colors: [
        _blueDark,
        _blue,
        _blueLight,
      ],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    );
  }

  // ============================================================
  // SUMMARY CARD
  // ============================================================

  Widget _buildSummaryCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Expanded(
      child: Container(
        padding:
            const EdgeInsets.all(11),
        decoration:
            BoxDecoration(
          color:
              Colors.white,
          borderRadius:
              BorderRadius.circular(
            14,
          ),
          border:
              Border.all(
            color:
                _border,
          ),
        ),
        child:
            Column(
          crossAxisAlignment:
              CrossAxisAlignment
                  .start,
          children: [
            Container(
              width:
                  30,
              height:
                  30,
              decoration:
                  BoxDecoration(
                color:
                    color.withValues(
                  alpha:
                      0.10,
                ),
                borderRadius:
                    BorderRadius.circular(
                  9,
                ),
              ),
              child:
                  Icon(
                icon,
                color:
                    color,
                size:
                    16,
              ),
            ),

            const SizedBox(
              height:
                  7,
            ),

            Text(
              value,
              maxLines:
                  1,
              overflow:
                  TextOverflow
                      .ellipsis,
              style:
                  const TextStyle(
                color:
                    _text,
                fontSize:
                    15,
                fontWeight:
                    FontWeight.w800,
              ),
            ),

            const SizedBox(
              height:
                  2,
            ),

            Text(
              title,
              maxLines:
                  2,
              overflow:
                  TextOverflow
                      .ellipsis,
              style:
                  const TextStyle(
                color:
                    _secondary,
                fontSize:
                    8,
                fontWeight:
                    FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // GRAPHIQUE UTILISATEURS / TRANSACTIONS
  // ============================================================

  Widget _buildPlatformChart() {
    if (_monthly.isEmpty) {
      return _buildNoData(
        'No monthly data available.',
      );
    }

    double maxValue = 0;

    for (final item in _monthly) {
      final users =
          _toDouble(item['users']);

      final transactions =
          _toDouble(
        item['transactions'],
      );

      if (users > maxValue) {
        maxValue = users;
      }

      if (transactions > maxValue) {
        maxValue = transactions;
      }
    }

    if (maxValue <= 0) {
      maxValue = 10;
    }

    return Container(
      width:
          double.infinity,
      padding:
          const EdgeInsets.all(14),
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
              _border,
        ),
      ),
      child:
          Column(
        crossAxisAlignment:
            CrossAxisAlignment
                .start,
        children: [
          const Text(
            'Platform Growth',
            style:
                TextStyle(
              color:
                  _text,
              fontSize:
                  14,
              fontWeight:
                  FontWeight.bold,
            ),
          ),

          const SizedBox(
            height:
                3,
          ),

          const Text(
            'Users and transactions • Last 7 months',
            style:
                TextStyle(
              color:
                  _secondary,
              fontSize:
                  9,
            ),
          ),

          const SizedBox(
            height:
                14,
          ),

          SizedBox(
            height:
                210,
            child:
                BarChart(
              BarChartData(
                minY:
                    0,
                maxY:
                    maxValue *
                        1.25,
                borderData:
                    FlBorderData(
                  show:
                      false,
                ),
                gridData:
                    const FlGridData(
                  show:
                      true,
                  drawVerticalLine:
                      false,
                ),

                titlesData:
                    FlTitlesData(
                  topTitles:
                      const AxisTitles(
                    sideTitles:
                        SideTitles(
                      showTitles:
                          false,
                    ),
                  ),
                  rightTitles:
                      const AxisTitles(
                    sideTitles:
                        SideTitles(
                      showTitles:
                          false,
                    ),
                  ),
                  leftTitles:
                      AxisTitles(
                    sideTitles:
                        SideTitles(
                      showTitles:
                          true,
                      reservedSize:
                          35,
                      getTitlesWidget:
                          (value,
                              meta) {
                        return Text(
                          value
                              .toInt()
                              .toString(),
                          style:
                              const TextStyle(
                            fontSize:
                                7,
                            color:
                                _secondary,
                          ),
                        );
                      },
                    ),
                  ),
                  bottomTitles:
                      AxisTitles(
                    sideTitles:
                        SideTitles(
                      showTitles:
                          true,
                      reservedSize:
                          25,
                      getTitlesWidget:
                          (value,
                              meta) {
                        final index =
                            value.toInt();

                        if (index <
                                0 ||
                            index >=
                                _monthly.length) {
                          return const SizedBox();
                        }

                        return Text(
                          _monthly[index]
                                  ['month']
                              ?.toString() ??
                              '',
                          style:
                              const TextStyle(
                            fontSize:
                                8,
                            color:
                                _secondary,
                          ),
                        );
                      },
                    ),
                  ),
                ),

                barGroups:
                    List.generate(
                  _monthly.length,
                  (index) {
                    final users =
                        _toDouble(
                      _monthly[index]
                          ['users'],
                    );

                    final transactions =
                        _toDouble(
                      _monthly[index]
                          ['transactions'],
                    );

                    return BarChartGroupData(
                      x:
                          index,
                      barsSpace:
                          3,
                      barRods: [
                        BarChartRodData(
                          toY:
                              users,
                          color:
                              _blue,
                          width:
                              7,
                          borderRadius:
                              BorderRadius.circular(
                            3,
                          ),
                        ),
                        BarChartRodData(
                          toY:
                              transactions,
                          color:
                              _purple,
                          width:
                              7,
                          borderRadius:
                              BorderRadius.circular(
                            3,
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),

          const SizedBox(
            height:
                8,
          ),

          Row(
            mainAxisAlignment:
                MainAxisAlignment
                    .center,
            children: [
              _buildLegend(
                _blue,
                'Users',
              ),
              const SizedBox(
                width:
                    15,
              ),
              _buildLegend(
                _purple,
                'Transactions',
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ============================================================
  // GRAPHIQUE REVENUS / DEPENSES
  // ============================================================

  Widget _buildFinanceChart() {
    if (_monthly.isEmpty) {
      return _buildNoData(
        'No financial data available.',
      );
    }

    double maxValue = 0;

    for (final item in _monthly) {
      final income =
          _toDouble(
        item['income'],
      );

      final expense =
          _toDouble(
        item['expense'],
      );

      if (income > maxValue) {
        maxValue = income;
      }

      if (expense > maxValue) {
        maxValue = expense;
      }
    }

    if (maxValue <= 0) {
      maxValue = 1000;
    }

    return Container(
      width:
          double.infinity,
      padding:
          const EdgeInsets.all(14),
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
              _border,
        ),
      ),
      child:
          Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          const Text(
            'Financial Activity',
            style:
                TextStyle(
              color:
                  _text,
              fontSize:
                  14,
              fontWeight:
                  FontWeight.bold,
            ),
          ),

          const SizedBox(
            height:
                3,
          ),

          const Text(
            'Income and expenses • Last 7 months',
            style:
                TextStyle(
              color:
                  _secondary,
              fontSize:
                  9,
            ),
          ),

          const SizedBox(
            height:
                14,
          ),

          SizedBox(
            height:
                210,
            child:
                BarChart(
              BarChartData(
                minY:
                    0,
                maxY:
                    maxValue *
                        1.20,
                borderData:
                    FlBorderData(
                  show:
                      false,
                ),
                gridData:
                    const FlGridData(
                  show:
                      true,
                  drawVerticalLine:
                      false,
                ),
                titlesData:
                    FlTitlesData(
                  topTitles:
                      const AxisTitles(
                    sideTitles:
                        SideTitles(
                      showTitles:
                          false,
                    ),
                  ),
                  rightTitles:
                      const AxisTitles(
                    sideTitles:
                        SideTitles(
                      showTitles:
                          false,
                    ),
                  ),
                  leftTitles:
                      AxisTitles(
                    sideTitles:
                        SideTitles(
                      showTitles:
                          true,
                      reservedSize:
                          45,
                      getTitlesWidget:
                          (value,
                              meta) {
                        return Text(
                          value
                              .toInt()
                              .toString(),
                          style:
                              const TextStyle(
                            fontSize:
                                7,
                            color:
                                _secondary,
                          ),
                        );
                      },
                    ),
                  ),
                  bottomTitles:
                      AxisTitles(
                    sideTitles:
                        SideTitles(
                      showTitles:
                          true,
                      reservedSize:
                          25,
                      getTitlesWidget:
                          (value,
                              meta) {
                        final index =
                            value.toInt();

                        if (index <
                                0 ||
                            index >=
                                _monthly.length) {
                          return const SizedBox();
                        }

                        return Text(
                          _monthly[index]
                                  ['month']
                              ?.toString() ??
                              '',
                          style:
                              const TextStyle(
                            fontSize:
                                8,
                            color:
                                _secondary,
                          ),
                        );
                      },
                    ),
                  ),
                ),

                barGroups:
                    List.generate(
                  _monthly.length,
                  (index) {
                    final income =
                        _toDouble(
                      _monthly[index]
                          ['income'],
                    );

                    final expense =
                        _toDouble(
                      _monthly[index]
                          ['expense'],
                    );

                    return BarChartGroupData(
                      x:
                          index,
                      barsSpace:
                          3,
                      barRods: [
                        BarChartRodData(
                          toY:
                              income,
                          color:
                              _green,
                          width:
                              8,
                          borderRadius:
                              BorderRadius.circular(
                            3,
                          ),
                        ),
                        BarChartRodData(
                          toY:
                              expense,
                          color:
                              _red,
                          width:
                              8,
                          borderRadius:
                              BorderRadius.circular(
                            3,
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),

          const SizedBox(
            height:
                8,
          ),

          Row(
            mainAxisAlignment:
                MainAxisAlignment.center,
            children: [
              _buildLegend(
                _green,
                'Income',
              ),
              const SizedBox(
                width:
                    15,
              ),
              _buildLegend(
                _red,
                'Expenses',
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ============================================================
  // LEGEND
  // ============================================================

  Widget _buildLegend(
    Color color,
    String text,
  ) {
    return Row(
      children: [
        Container(
          width:
              8,
          height:
              8,
          decoration:
              BoxDecoration(
            color:
                color,
            shape:
                BoxShape.circle,
          ),
        ),
        const SizedBox(
          width:
              5,
        ),
        Text(
          text,
          style:
              const TextStyle(
            color:
                _secondary,
            fontSize:
                9,
            fontWeight:
                FontWeight.w600,
          ),
        ),
      ],
    );
  }

  // ============================================================
  // NO DATA
  // ============================================================

  Widget _buildNoData(
    String message,
  ) {
    return Container(
      width:
          double.infinity,
      padding:
          const EdgeInsets.all(
        35,
      ),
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
              _border,
        ),
      ),
      child:
          Center(
        child:
            Text(
          message,
          style:
              const TextStyle(
            color:
                _secondary,
            fontSize:
                11,
          ),
        ),
      ),
    );
  }

  // ============================================================
  // FINANCIAL INFO
  // ============================================================

  Widget _buildFinanceInfo() {
    return Container(
      width:
          double.infinity,
      padding:
          const EdgeInsets.all(
        16,
      ),
      decoration:
          BoxDecoration(
        gradient:
            _blueGradient,
        borderRadius:
            BorderRadius.circular(
          16,
        ),
      ),
      child:
          Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          const Text(
            'Financial Overview',
            style:
                TextStyle(
              color:
                  Colors.white,
              fontSize:
                  14,
              fontWeight:
                  FontWeight.bold,
            ),
          ),

          const SizedBox(
            height:
                12,
          ),

          Row(
            children: [
              Expanded(
                child:
                    _whiteInfo(
                  'Total Income',
                  _formatMoney(
                    _totalIncome,
                  ),
                ),
              ),
              Expanded(
                child:
                    _whiteInfo(
                  'Total Expenses',
                  _formatMoney(
                    _totalExpense,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(
            height:
                10,
          ),

          Row(
            children: [
              Expanded(
                child:
                    _whiteInfo(
                  'Total Savings',
                  _formatMoney(
                    _totalSavings,
                  ),
                ),
              ),
              Expanded(
                child:
                    _whiteInfo(
                  'New Users',
                  _newUsersThisMonth
                      .toString(),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _whiteInfo(
    String title,
    String value,
  ) {
    return Column(
      crossAxisAlignment:
          CrossAxisAlignment
              .start,
      children: [
        Text(
          title,
          style:
              const TextStyle(
            color:
                Colors.white70,
            fontSize:
                9,
          ),
        ),
        const SizedBox(
          height:
              3,
        ),
        Text(
          value,
          style:
              const TextStyle(
            color:
                Colors.white,
            fontSize:
                13,
            fontWeight:
                FontWeight.bold,
          ),
        ),
      ],
    );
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
          _background,

      body:
          SafeArea(
        child:
            Center(
          child:
              Container(
            width:
                double.infinity,
            constraints:
                const BoxConstraints(
              maxWidth:
                  420,
            ),
            color:
                _surface,

            child:
                Column(
              children: [
                // ==================================================
                // HEADER
                // ==================================================

                Container(
                  width:
                      double.infinity,
                  padding:
                      const EdgeInsets.fromLTRB(
                    10,
                    14,
                    10,
                    15,
                  ),
                  decoration:
                      BoxDecoration(
                    gradient:
                        _blueGradient,
                    borderRadius:
                        const BorderRadius
                            .vertical(
                      bottom:
                          Radius.circular(
                        20,
                      ),
                    ),
                  ),
                  child:
                      Row(
                    children: [
                      IconButton(
                        onPressed: () {
                          Navigator.pop(
                            context,
                          );
                        },
                        icon:
                            const Icon(
                          Icons.arrow_back,
                          color:
                              Colors.white,
                        ),
                      ),

                      const Expanded(
                        child:
                            Column(
                          crossAxisAlignment:
                              CrossAxisAlignment
                                  .start,
                          children: [
                            Text(
                              'Administration',
                              style:
                                  TextStyle(
                                color:
                                    Colors.white70,
                                fontSize:
                                    9,
                              ),
                            ),
                            SizedBox(
                              height:
                                  2,
                            ),
                            Text(
                              'Global Statistics',
                              style:
                                  TextStyle(
                                color:
                                    Colors.white,
                                fontSize:
                                    20,
                                fontWeight:
                                    FontWeight.w800,
                              ),
                            ),
                            SizedBox(
                              height:
                                  2,
                            ),
                            Text(
                              'Overall MoneyManager platform data',
                              style:
                                  TextStyle(
                                color:
                                    Colors.white70,
                                fontSize:
                                    9,
                              ),
                            ),
                          ],
                        ),
                      ),

                      IconButton(
                        onPressed:
                            _loadStatistics,
                        icon:
                            const Icon(
                          Icons.refresh,
                          color:
                              Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),

                // ==================================================
                // CONTENU
                // ==================================================

                Expanded(
                  child:
                      _isLoading
                          ? const Center(
                              child:
                                  CircularProgressIndicator(
                                color:
                                    _blue,
                              ),
                            )
                          : RefreshIndicator(
                              color:
                                  _blue,
                              onRefresh:
                                  _loadStatistics,
                              child:
                                  SingleChildScrollView(
                                physics:
                                    const AlwaysScrollableScrollPhysics(),
                                padding:
                                    const EdgeInsets.fromLTRB(
                                  12,
                                  14,
                                  12,
                                  30,
                                ),
                                child:
                                    Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    // ==================================
                                    // USERS
                                    // ==================================

                                    Row(
                                      children: [
                                        _buildSummaryCard(
                                          title:
                                              'Total Users',
                                          value:
                                              _totalUsers.toString(),
                                          icon:
                                              Icons.people_outline,
                                          color:
                                              _blue,
                                        ),
                                        const SizedBox(
                                          width:
                                              8,
                                        ),
                                        _buildSummaryCard(
                                          title:
                                              'Active Users',
                                          value:
                                              _activeUsers.toString(),
                                          icon:
                                              Icons.check_circle_outline,
                                          color:
                                              _green,
                                        ),
                                        const SizedBox(
                                          width:
                                              8,
                                        ),
                                        _buildSummaryCard(
                                          title:
                                              'Suspended',
                                          value:
                                              _suspendedUsers.toString(),
                                          icon:
                                              Icons.pause_circle_outline,
                                          color:
                                              _orange,
                                        ),
                                      ],
                                    ),

                                    const SizedBox(
                                      height:
                                          8,
                                    ),

                                    // ==================================
                                    // PLATFORM
                                    // ==================================

                                    Row(
                                      children: [
                                        _buildSummaryCard(
                                          title:
                                              'Transactions',
                                          value:
                                              _totalTransactions.toString(),
                                          icon:
                                              Icons.receipt_long_outlined,
                                          color:
                                              _purple,
                                        ),
                                        const SizedBox(
                                          width:
                                              8,
                                        ),
                                        _buildSummaryCard(
                                          title:
                                              'Categories',
                                          value:
                                              _totalCategories.toString(),
                                          icon:
                                              Icons.category_outlined,
                                          color:
                                              _blue,
                                        ),
                                        const SizedBox(
                                          width:
                                              8,
                                        ),
                                        _buildSummaryCard(
                                          title:
                                              'Budgets',
                                          value:
                                              _totalBudgets.toString(),
                                          icon:
                                              Icons.account_balance_wallet_outlined,
                                          color:
                                              _orange,
                                        ),
                                      ],
                                    ),

                                    const SizedBox(
                                      height:
                                          8,
                                    ),

                                    Row(
                                      children: [
                                        _buildSummaryCard(
                                          title:
                                              'Savings Goals',
                                          value:
                                              _totalGoals.toString(),
                                          icon:
                                              Icons.track_changes,
                                          color:
                                              _purple,
                                        ),
                                        const SizedBox(
                                          width:
                                              8,
                                        ),
                                        _buildSummaryCard(
                                          title:
                                              'Transactions This Month',
                                          value:
                                              _transactionsThisMonth.toString(),
                                          icon:
                                              Icons.calendar_month_outlined,
                                          color:
                                              _green,
                                        ),
                                        const SizedBox(
                                          width:
                                              8,
                                        ),
                                        _buildSummaryCard(
                                          title:
                                              'New Users This Month',
                                          value:
                                              _newUsersThisMonth.toString(),
                                          icon:
                                              Icons.person_add_alt_1_outlined,
                                          color:
                                              _blue,
                                        ),
                                      ],
                                    ),

                                    const SizedBox(
                                      height:
                                          16,
                                    ),

                                    _buildFinanceInfo(),

                                    const SizedBox(
                                      height:
                                          16,
                                    ),

                                    _buildPlatformChart(),

                                    const SizedBox(
                                      height:
                                          16,
                                    ),

                                    _buildFinanceChart(),
                                  ],
                                ),
                              ),
                            ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}