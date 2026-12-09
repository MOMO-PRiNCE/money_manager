import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
 
import '../auth/login_screen.dart';
import 'admin_users_screen.dart';
import 'admin_categories_screen.dart';
import 'admin_global_statistics_screen.dart';
 
class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});
 
  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}
 
class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  final SupabaseClient _supabase = Supabase.instance.client;
 
  static const Color _blue = Color(0xFF3B82F6);
  static const Color _blueDark = Color(0xFF1D4ED8);
  static const Color _blueLight = Color(0xFF60A5FA);
  static const Color _background = Color(0xFF1E293B);
  static const Color _surface = Color(0xFFF8FAFC);
  static const Color _text = Color(0xFF0F172A);
  static const Color _secondary = Color(0xFF64748B);
  static const Color _border = Color(0xFFE2E8F0);
  static const Color _green = Color(0xFF10B981);
  static const Color _orange = Color(0xFFF59E0B);
  static const Color _purple = Color(0xFF8B5CF6);
  static const Color _red = Color(0xFFEF4444);
 
  bool _isLoading = true;
 
  int _totalUsers = 0;
  int _activeUsers = 0;
  int _newUsers = 0;
 
  final List<double> _usersByMonth = [
    40,
    52,
    67,
    85,
    105,
    118,
    124,
  ];
 
  final List<String> _monthLabels = [
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
  ];
 
  @override
  void initState() {
    super.initState();
 
    _chargerDashboard();
  }
 
  Future<void> _chargerDashboard() async {
    if (!mounted) return;
 
    setState(() {
      _isLoading = true;
    });
 
    try {
      final dynamic adminResult = await _supabase.rpc('is_admin');
 
      bool isAdmin = false;
 
      if (adminResult is bool) {
        isAdmin = adminResult;
      } else if (adminResult is String) {
        isAdmin = adminResult.toLowerCase() == 'true';
      }
 
      if (!isAdmin) {
        await _supabase.auth.signOut();
 
        if (!mounted) return;
 
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(
            builder: (_) => const LoginScreen(),
          ),
          (route) => false,
        );
 
        return;
      }
 
      try {
        final dynamic usersResponse = await _supabase.rpc(
          'admin_get_users',
        );
 
        final List<Map<String, dynamic>> users =
            List<Map<String, dynamic>>.from(
          usersResponse as List,
        );
 
        _totalUsers = users.length;
 
        _activeUsers = users.where(
          (user) {
            final status = user['status']?.toString().toLowerCase().trim();
 
            return status != 'suspended' && status != 'deleted';
          },
        ).length;
 
        final DateTime dateLimite = DateTime.now().subtract(
          const Duration(
            days: 30,
          ),
        );
 
        _newUsers = users.where(
          (user) {
            final createdAt = user['created_at'];
 
            if (createdAt == null) {
              return false;
            }
 
            final parsed = DateTime.tryParse(
              createdAt.toString(),
            );
 
            if (parsed == null) {
              return false;
            }
 
            return parsed.isAfter(
              dateLimite,
            );
          },
        ).length;
      } catch (e) {
        debugPrint(
          'Erreur utilisateurs dashboard: $e',
        );
 
        _totalUsers = 0;
        _activeUsers = 0;
        _newUsers = 0;
      }
 
      if (!mounted) return;
 
      setState(() {
        _isLoading = false;
      });
    } catch (error, stackTrace) {
      debugPrint(
        'ADMIN DASHBOARD ERROR: $error',
      );
 
      debugPrint(
        'STACK TRACE: $stackTrace',
      );
 
      if (!mounted) return;
 
      setState(() {
        _isLoading = false;
      });
 
      _showMessage(
        'Unable to load dashboard data.',
        error: true,
      );
    }
  }
 
  void _showMessage(
    String message, {
    bool error = false,
  }) {
    if (!mounted) return;
 
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
 
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: const TextStyle(
            fontWeight: FontWeight.w500,
          ),
        ),
        backgroundColor: error ? _red : _green,
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(
            12,
          ),
        ),
      ),
    );
  }
 
  Future<void> _confirmLogout() async {
    if (!mounted) return;
 
    final bool? confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (
        BuildContext dialogContext,
      ) {
        return AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(
              18,
            ),
          ),
          title: const Text(
            'Logout',
            style: TextStyle(
              color: _text,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          content: const Text(
            'Are you sure you want to logout from the admin panel?',
            style: TextStyle(
              color: _secondary,
              fontSize: 13,
              height: 1.4,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(
                  dialogContext,
                ).pop(false);
              },
              child: const Text(
                'Cancel',
                style: TextStyle(
                  color: _secondary,
                ),
              ),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.of(
                  dialogContext,
                ).pop(true);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: _red,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(
                    10,
                  ),
                ),
              ),
              child: const Text(
                'Logout',
              ),
            ),
          ],
        );
      },
    );
 
    if (confirmed != true) {
      return;
    }
 
    try {
      await _supabase.auth.signOut();
 
      if (!mounted) return;
 
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(
          builder: (_) => const LoginScreen(),
        ),
        (route) => false,
      );
    } catch (e) {
      debugPrint(
        'Erreur déconnexion admin: $e',
      );
 
      _showMessage(
        'Unable to logout.',
        error: true,
      );
    }
  }
 
  Future<void> _openUsers() async {
    debugPrint(
      'ADMIN: opening users screen',
    );
 
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (
          BuildContext context,
        ) {
          return const AdminUsersScreen();
        },
      ),
    );
 
    if (!mounted) return;
 
    await _chargerDashboard();
  }
 
  Future<void> _openCategories() async {
    debugPrint(
      'ADMIN: opening categories screen',
    );
 
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (
          BuildContext context,
        ) {
          return const AdminCategoriesScreen();
        },
      ),
    );
 
    if (!mounted) return;
 
    await _chargerDashboard();
  }
 
  Future<void> _openStatistics() async {
    debugPrint(
      'ADMIN: opening global statistics screen',
    );
 
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (
          BuildContext context,
        ) {
          return const AdminGlobalStatisticsScreen();
        },
      ),
    );
 
    if (!mounted) return;
 
    await _chargerDashboard();
  }
 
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
 
  Widget _buildStatCard({
    required String title,
    required String value,
    required String subtitle,
    required IconData icon,
    required Color iconColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(
        13,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(
          14,
        ),
        border: Border.all(
          color: _border,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: iconColor.withValues(
                alpha: 0.10,
              ),
              borderRadius: BorderRadius.circular(
                10,
              ),
            ),
            child: Icon(
              icon,
              size: 18,
              color: iconColor,
            ),
          ),
          const SizedBox(
            width: 9,
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 9,
                    color: _secondary,
                  ),
                ),
                const SizedBox(
                  height: 3,
                ),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 18,
                    color: _text,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(
                  height: 2,
                ),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 8,
                    color: _green,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
 
  Widget _buildQuickAction({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(
        14,
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(
          14,
        ),
        splashColor: _blue.withValues(
          alpha: 0.10,
        ),
        highlightColor: _blue.withValues(
          alpha: 0.05,
        ),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(
            horizontal: 10,
            vertical: 12,
          ),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(
              14,
            ),
            border: Border.all(
              color: _border,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: _blue.withValues(
                    alpha: 0.10,
                  ),
                  borderRadius: BorderRadius.circular(
                    9,
                  ),
                ),
                child: Icon(
                  icon,
                  size: 16,
                  color: _blue,
                ),
              ),
              const SizedBox(
                width: 7,
              ),
              Expanded(
                child: Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                    color: _text,
                  ),
                ),
              ),
              const SizedBox(
                width: 4,
              ),
              const Icon(
                Icons.arrow_forward_ios_rounded,
                size: 12,
                color: _secondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
 
  Widget _buildGrowthChart() {
    double maxValue = 0;
 
    for (final value in _usersByMonth) {
      if (value > maxValue) {
        maxValue = value;
      }
    }
 
    if (maxValue <= 0) {
      maxValue = 100;
    }
 
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(
        14,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(
          16,
        ),
        border: Border.all(
          color: _border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'User Growth',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: _text,
            ),
          ),
          const SizedBox(
            height: 2,
          ),
          const Text(
            'Registered users • 7 months',
            style: TextStyle(
              fontSize: 9,
              color: _secondary,
            ),
          ),
          const SizedBox(
            height: 16,
          ),
          SizedBox(
            height: 190,
            child: BarChart(
              BarChartData(
                minY: 0,
                maxY: maxValue * 1.20,
                borderData: FlBorderData(
                  show: false,
                ),
                gridData: const FlGridData(
                  show: true,
                  drawVerticalLine: false,
                ),
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: false,
                    ),
                  ),
                  rightTitles: const AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: false,
                    ),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 35,
                      getTitlesWidget: (
                        value,
                        meta,
                      ) {
                        return Text(
                          value.toInt().toString(),
                          style: const TextStyle(
                            fontSize: 7,
                            color: _secondary,
                          ),
                        );
                      },
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 24,
                      getTitlesWidget: (
                        value,
                        meta,
                      ) {
                        final index = value.toInt();
 
                        if (index < 0 || index >= _monthLabels.length) {
                          return const SizedBox();
                        }
 
                        return Text(
                          _monthLabels[index],
                          style: const TextStyle(
                            fontSize: 8,
                            color: _secondary,
                          ),
                        );
                      },
                    ),
                  ),
                ),
                barGroups: List.generate(
                  _monthLabels.length,
                  (
                    index,
                  ) {
                    return BarChartGroupData(
                      x: index,
                      barRods: [
                        BarChartRodData(
                          toY: _usersByMonth[index],
                          color: _blue,
                          width: 10,
                          borderRadius: BorderRadius.circular(
                            4,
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
            height: 8,
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                  color: _blue,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(
                width: 5,
              ),
              const Text(
                'Users',
                style: TextStyle(
                  fontSize: 9,
                  color: _secondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
 
  Widget _buildHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(
        16,
        14,
        12,
        16,
      ),
      decoration: BoxDecoration(
        gradient: _blueGradient,
        borderRadius: const BorderRadius.vertical(
          bottom: Radius.circular(
            20,
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Administration',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 9,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    SizedBox(
                      height: 2,
                    ),
                    Text(
                      'Admin Dashboard',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 21,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    SizedBox(
                      height: 2,
                    ),
                    Text(
                      'MoneyManager • Control Center',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 9,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Refresh',
                onPressed: _isLoading ? null : _chargerDashboard,
                icon: const Icon(
                  Icons.refresh,
                  color: Colors.white,
                  size: 20,
                ),
              ),
              IconButton(
                tooltip: 'Logout',
                onPressed: _confirmLogout,
                icon: const Icon(
                  Icons.logout,
                  color: Colors.white,
                  size: 20,
                ),
              ),
            ],
          ),
          const SizedBox(
            height: 12,
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _buildHeaderTab(
                  label: 'Dashboard',
                  selected: true,
                  onTap: () {},
                ),
                _buildHeaderTab(
                  label: 'Users',
                  selected: false,
                  onTap: _openUsers,
                ),
                _buildHeaderTab(
                  label: 'Categories',
                  selected: false,
                  onTap: _openCategories,
                ),
                _buildHeaderTab(
                  label: 'Statistics',
                  selected: false,
                  onTap: _openStatistics,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
 
  Widget _buildHeaderTab({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(
        20,
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(
          20,
        ),
        splashColor: Colors.white24,
        highlightColor: Colors.white12,
        child: Container(
          margin: const EdgeInsets.only(
            right: 6,
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 7,
          ),
          decoration: BoxDecoration(
            color: selected
                ? Colors.white.withValues(
                    alpha: 0.24,
                  )
                : Colors.white.withValues(
                    alpha: 0.10,
                  ),
            borderRadius: BorderRadius.circular(
              20,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: Colors.white,
              fontSize: 8,
              fontWeight: selected ? FontWeight.bold : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
 
  @override
  Widget build(
    BuildContext context,
  ) {
    return Scaffold(
      backgroundColor: _background,
      body: SafeArea(
        child: Center(
          child: Container(
            width: double.infinity,
            constraints: const BoxConstraints(
              maxWidth: 420,
            ),
            color: _surface,
            child: Column(
              children: [
                _buildHeader(),
                Expanded(
                  child: _isLoading
                      ? const Center(
                          child: CircularProgressIndicator(
                            color: _blue,
                          ),
                        )
                      : RefreshIndicator(
                          color: _blue,
                          onRefresh: _chargerDashboard,
                          child: SingleChildScrollView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            padding: const EdgeInsets.fromLTRB(
                              14,
                              14,
                              14,
                              30,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: _buildStatCard(
                                        title: 'Total Users',
                                        value: _totalUsers.toString(),
                                        subtitle: '$_newUsers new this month',
                                        icon: Icons.people_outline,
                                        iconColor: _blue,
                                      ),
                                    ),
                                    const SizedBox(
                                      width: 8,
                                    ),
                                    Expanded(
                                      child: _buildStatCard(
                                        title: 'Active Users',
                                        value: _activeUsers.toString(),
                                        subtitle: 'Currently active',
                                        icon: Icons.check_circle_outline,
                                        iconColor: _green,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(
                                  height: 8,
                                ),
                                SizedBox(
                                  width: double.infinity,
                                  child: _buildStatCard(
                                    title: 'New Registrations',
                                    value: _newUsers.toString(),
                                    subtitle: 'Last 30 days',
                                    icon: Icons.person_add_alt_1_outlined,
                                    iconColor: _purple,
                                  ),
                                ),
                                const SizedBox(
                                  height: 16,
                                ),
                                _buildGrowthChart(),
                                const SizedBox(
                                  height: 16,
                                ),
                                Row(
                                  children: [
                                    Expanded(
                                      child: _buildQuickAction(
                                        icon: Icons.people_outline,
                                        title: 'Manage Users',
                                        onTap: _openUsers,
                                      ),
                                    ),
                                    const SizedBox(
                                      width: 8,
                                    ),
                                    Expanded(
                                      child: _buildQuickAction(
                                        icon: Icons.category_outlined,
                                        title: 'Manage Categories',
                                        onTap: _openCategories,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(
                                  height: 8,
                                ),
                                _buildQuickAction(
                                  icon: Icons.bar_chart_outlined,
                                  title: 'Global Statistics',
                                  onTap: _openStatistics,
                                ),
                                const SizedBox(
                                  height: 18,
                                ),
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.all(
                                    14,
                                  ),
                                  decoration: BoxDecoration(
                                    gradient: _blueGradient,
                                    borderRadius: BorderRadius.circular(
                                      16,
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 42,
                                        height: 42,
                                        decoration: BoxDecoration(
                                          color: Colors.white.withValues(
                                            alpha: 0.16,
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                        ),
                                        child: const Icon(
                                          Icons.admin_panel_settings_outlined,
                                          color: Colors.white,
                                          size: 22,
                                        ),
                                      ),
                                      const SizedBox(
                                        width: 10,
                                      ),
                                      const Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              'Administrator access',
                                              style: TextStyle(
                                                color: Colors.white,
                                                fontSize: 13,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                            SizedBox(
                                              height: 3,
                                            ),
                                            Text(
                                              'This dashboard is restricted to the authorized administrator.',
                                              style: TextStyle(
                                                color: Colors.white70,
                                                fontSize: 9,
                                                height: 1.3,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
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
 