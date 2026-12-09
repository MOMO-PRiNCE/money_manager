import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AdminUsersScreen extends StatefulWidget {
  const AdminUsersScreen({super.key});

  @override
  State<AdminUsersScreen> createState() =>
      _AdminUsersScreenState();
}

class _AdminUsersScreenState
    extends State<AdminUsersScreen> {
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

  static const Color _orange =
      Color(0xFFF59E0B);

  static const Color _red =
      Color(0xFFEF4444);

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

  List<Map<String, dynamic>> _users = [];

  // ============================================================
  // INIT
  // ============================================================

  @override
  void initState() {
    super.initState();

    _loadUsers();
  }

  // ============================================================
  // CHARGER LES UTILISATEURS
  // ============================================================

  Future<void> _loadUsers() async {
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
        'admin_get_users',
      );

      final users =
          List<Map<String, dynamic>>.from(
        response,
      );

      if (!mounted) return;

      setState(() {
        _users = users;
        _isLoading = false;
      });
    } catch (error, stackTrace) {
      debugPrint(
        'ADMIN USERS ERROR: $error',
      );

      debugPrint(
        'STACK TRACE: $stackTrace',
      );

      if (!mounted) return;

      setState(() {
        _isLoading = false;
      });

      _showMessage(
        'Unable to load users.',
        error: true,
      );
    }
  }

  // ============================================================
  // CONFIRMATION
  // ============================================================

  Future<bool> _showConfirmation({
    required String title,
    required String message,
    required String confirmText,
    required Color confirmColor,
  }) async {
    final result =
        await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: Colors.white,

          title: Text(
            title,
            style:
                const TextStyle(
              color: _text,
              fontWeight:
                  FontWeight.bold,
            ),
          ),

          content: Text(
            message,
            style:
                const TextStyle(
              color: _secondary,
              fontSize: 13,
              height: 1.4,
            ),
          ),

          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(
                  dialogContext,
                  false,
                );
              },
              child: const Text(
                'Cancel',
              ),
            ),

            ElevatedButton(
              onPressed: () {
                Navigator.pop(
                  dialogContext,
                  true,
                );
              },
              style:
                  ElevatedButton.styleFrom(
                backgroundColor:
                    confirmColor,
                foregroundColor:
                    Colors.white,
              ),
              child: Text(
                confirmText,
              ),
            ),
          ],
        );
      },
    );

    return result == true;
  }

  // ============================================================
  // SUSPENDRE
  // ============================================================

  Future<void> _suspendUser(
    Map<String, dynamic> user,
  ) async {
    final name =
        user['full_name']
                ?.toString()
                .trim()
                .isNotEmpty ==
            true
        ? user['full_name'].toString()
        : 'this user';

    final confirmed =
        await _showConfirmation(
      title: 'Suspend user',
      message:
          'Are you sure you want to suspend $name?',
      confirmText: 'Suspend',
      confirmColor: _orange,
    );

    if (!confirmed) return;

    try {
      await _supabase.rpc(
        'admin_set_user_status',
        params: {
          'p_user_id':
              user['id'],
          'p_status':
              'suspended',
        },
      );

      if (!mounted) return;

      _showMessage(
        'User suspended successfully.',
      );

      await _loadUsers();
    } catch (error) {
      debugPrint(
        'SUSPEND ERROR: $error',
      );

      _showMessage(
        'Unable to suspend this user.',
        error: true,
      );
    }
  }

  // ============================================================
  // ACTIVER
  // ============================================================

  Future<void> _activateUser(
    Map<String, dynamic> user,
  ) async {
    final name =
        user['full_name']
                ?.toString()
                .trim()
                .isNotEmpty ==
            true
        ? user['full_name'].toString()
        : 'this user';

    final confirmed =
        await _showConfirmation(
      title: 'Activate user',
      message:
          'Are you sure you want to activate $name?',
      confirmText: 'Activate',
      confirmColor: _green,
    );

    if (!confirmed) return;

    try {
      await _supabase.rpc(
        'admin_set_user_status',
        params: {
          'p_user_id':
              user['id'],
          'p_status':
              'active',
        },
      );

      if (!mounted) return;

      _showMessage(
        'User activated successfully.',
      );

      await _loadUsers();
    } catch (error) {
      debugPrint(
        'ACTIVATE ERROR: $error',
      );

      _showMessage(
        'Unable to activate this user.',
        error: true,
      );
    }
  }

  // ============================================================
  // SUPPRIMER
  // ============================================================

  Future<void> _deleteUser(
    Map<String, dynamic> user,
  ) async {
    final name =
        user['full_name']
                ?.toString()
                .trim()
                .isNotEmpty ==
            true
        ? user['full_name'].toString()
        : 'this user';

    final confirmed =
        await _showConfirmation(
      title: 'Delete user',
      message:
          'Are you sure you want to permanently delete $name? '
          'This action cannot be undone.',
      confirmText: 'Delete',
      confirmColor: _red,
    );

    if (!confirmed) return;

    try {
      await _supabase.rpc(
        'admin_delete_user',
        params: {
          'p_user_id':
              user['id'],
        },
      );

      if (!mounted) return;

      _showMessage(
        'User deleted successfully.',
      );

      await _loadUsers();
    } catch (error) {
      debugPrint(
        'DELETE USER ERROR: $error',
      );

      _showMessage(
        'Unable to delete this user.',
        error: true,
      );
    }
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
  // USER CARD
  // ============================================================

  Widget _buildUserCard(
    Map<String, dynamic> user,
  ) {
    final fullName =
        user['full_name']
                ?.toString()
                .trim()
                .isNotEmpty ==
            true
        ? user['full_name'].toString()
        : 'Unnamed User';

    final email =
        user['email']
                ?.toString() ??
            'No email';

    final phone =
        user['phone']
                ?.toString()
                .trim() ??
            '';

    final currency =
        user['currency']
                ?.toString()
                .trim()
                .isNotEmpty ==
            true
        ? user['currency'].toString()
        : 'XAF';

    final status =
        user['status']
                ?.toString() ??
            'active';

    final bool isSuspended =
        status == 'suspended';

    final createdAt =
        user['created_at']
            ?.toString();

    return Container(
      width: double.infinity,
      margin:
          const EdgeInsets.only(
        bottom: 12,
      ),
      padding:
          const EdgeInsets.all(15),
      decoration:
          BoxDecoration(
        color: Colors.white,
        borderRadius:
            BorderRadius.circular(16),
        border: Border.all(
          color: isSuspended
              ? _orange.withValues(
                  alpha: 0.35,
                )
              : _border,
        ),
      ),
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          // ======================================================
          // HEADER
          // ======================================================

          Row(
            children: [
              Container(
                width: 45,
                height: 45,
                alignment:
                    Alignment.center,
                decoration:
                    BoxDecoration(
                  gradient:
                      _blueGradient,
                  shape:
                      BoxShape.circle,
                ),
                child:
                    Text(
                  _getInitials(
                    fullName,
                  ),
                  style:
                      const TextStyle(
                    color:
                        Colors.white,
                    fontWeight:
                        FontWeight.bold,
                  ),
                ),
              ),

              const SizedBox(
                width: 11,
              ),

              Expanded(
                child:
                    Column(
                  crossAxisAlignment:
                      CrossAxisAlignment
                          .start,
                  children: [
                    Text(
                      fullName,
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
                            14,
                        fontWeight:
                            FontWeight
                                .bold,
                      ),
                    ),

                    const SizedBox(
                      height: 3,
                    ),

                    Text(
                      email,
                      maxLines:
                          1,
                      overflow:
                          TextOverflow
                              .ellipsis,
                      style:
                          const TextStyle(
                        color:
                            _secondary,
                        fontSize:
                            10,
                      ),
                    ),
                  ],
                ),
              ),

              _buildStatusChip(
                status,
              ),
            ],
          ),

          const SizedBox(
            height: 13,
          ),

          // ======================================================
          // DETAILS
          // ======================================================

          Container(
            padding:
                const EdgeInsets.all(
              10,
            ),
            decoration:
                BoxDecoration(
              color:
                  _surface,
              borderRadius:
                  BorderRadius.circular(
                10,
              ),
            ),
            child:
                Column(
              children: [
                _buildInfoRow(
                  Icons
                      .phone_outlined,
                  'Phone',
                  phone.isEmpty
                      ? 'Not provided'
                      : phone,
                ),

                const SizedBox(
                  height: 6,
                ),

                _buildInfoRow(
                  Icons
                      .payments_outlined,
                  'Currency',
                  currency,
                ),

                const SizedBox(
                  height: 6,
                ),

                _buildInfoRow(
                  Icons
                      .calendar_today_outlined,
                  'Registered',
                  _formatDate(
                    createdAt,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(
            height: 13,
          ),

          // ======================================================
          // ACTIONS
          // ======================================================

          Row(
            children: [
              Expanded(
                child:
                    isSuspended
                        ? OutlinedButton.icon(
                            onPressed:
                                () =>
                                    _activateUser(
                              user,
                            ),
                            icon:
                                const Icon(
                              Icons
                                  .check_circle_outline,
                              size:
                                  16,
                            ),
                            label:
                                const Text(
                              'Activate',
                            ),
                            style:
                                OutlinedButton
                                    .styleFrom(
                              foregroundColor:
                                  _green,
                              side:
                                  const BorderSide(
                                color:
                                    _green,
                              ),
                            ),
                          )
                        : OutlinedButton.icon(
                            onPressed:
                                () =>
                                    _suspendUser(
                              user,
                            ),
                            icon:
                                const Icon(
                              Icons
                                  .pause_circle_outline,
                              size:
                                  16,
                            ),
                            label:
                                const Text(
                              'Suspend',
                            ),
                            style:
                                OutlinedButton
                                    .styleFrom(
                              foregroundColor:
                                  _orange,
                              side:
                                  const BorderSide(
                                color:
                                    _orange,
                              ),
                            ),
                          ),
              ),

              const SizedBox(
                width: 8,
              ),

              Expanded(
                child:
                    OutlinedButton.icon(
                  onPressed: () =>
                      _deleteUser(
                    user,
                  ),
                  icon:
                      const Icon(
                    Icons
                        .delete_outline,
                    size: 16,
                  ),
                  label:
                      const Text(
                    'Delete',
                  ),
                  style:
                      OutlinedButton
                          .styleFrom(
                    foregroundColor:
                        _red,
                    side:
                        const BorderSide(
                      color: _red,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ============================================================
  // INITIALS
  // ============================================================

  String _getInitials(
    String name,
  ) {
    final cleaned =
        name.trim();

    if (cleaned.isEmpty) {
      return 'U';
    }

    final parts =
        cleaned.split(
      RegExp(r'\s+'),
    );

    if (parts.length == 1) {
      return parts.first
          .substring(
            0,
            parts.first.length >=
                    2
                ? 2
                : 1,
          )
          .toUpperCase();
    }

    return '${parts.first[0]}${parts.last[0]}'
        .toUpperCase();
  }

  // ============================================================
  // STATUS CHIP
  // ============================================================

  Widget _buildStatusChip(
    String status,
  ) {
    final bool suspended =
        status == 'suspended';

    final color =
        suspended
            ? _orange
            : _green;

    return Container(
      padding:
          const EdgeInsets.symmetric(
        horizontal: 9,
        vertical: 5,
      ),
      decoration:
          BoxDecoration(
        color:
            color.withValues(
          alpha: 0.10,
        ),
        borderRadius:
            BorderRadius.circular(
          20,
        ),
      ),
      child:
          Text(
        suspended
            ? 'Suspended'
            : 'Active',
        style:
            TextStyle(
          color:
              color,
          fontSize:
              9,
          fontWeight:
              FontWeight.bold,
        ),
      ),
    );
  }

  // ============================================================
  // INFO ROW
  // ============================================================

  Widget _buildInfoRow(
    IconData icon,
    String label,
    String value,
  ) {
    return Row(
      children: [
        Icon(
          icon,
          size: 14,
          color: _secondary,
        ),

        const SizedBox(
          width: 7,
        ),

        Text(
          '$label:',
          style:
              const TextStyle(
            fontSize: 9,
            color:
                _secondary,
            fontWeight:
                FontWeight.w600,
          ),
        ),

        const SizedBox(
          width: 4,
        ),

        Expanded(
          child:
              Text(
            value,
            maxLines: 1,
            overflow:
                TextOverflow
                    .ellipsis,
            style:
                const TextStyle(
              fontSize: 9,
              color:
                  _text,
              fontWeight:
                  FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  // ============================================================
  // DATE
  // ============================================================

  String _formatDate(
    String? value,
  ) {
    if (value == null ||
        value.isEmpty) {
      return 'Unknown';
    }

    try {
      final date =
          DateTime.parse(value);

      return '${date.day.toString().padLeft(2, '0')}/'
          '${date.month.toString().padLeft(2, '0')}/'
          '${date.year}';
    } catch (_) {
      return 'Unknown';
    }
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

      body: SafeArea(
        child: Center(
          child: Container(
            width: double.infinity,
            constraints:
                const BoxConstraints(
              maxWidth: 420,
            ),
            color: _surface,

            child: Column(
              children: [
                // ==================================================
                // HEADER
                // ==================================================

                Container(
                  width: double.infinity,
                  padding:
                      const EdgeInsets.fromLTRB(
                    16,
                    15,
                    12,
                    17,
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

                  child: Row(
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

                      const SizedBox(
                        width: 2,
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
                              height: 2,
                            ),
                            Text(
                              'Manage Users',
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
                              height: 2,
                            ),
                            Text(
                              'View and manage application accounts',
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
                            _loadUsers,
                        icon:
                            const Icon(
                          Icons.refresh,
                          color:
                              Colors.white,
                          size: 20,
                        ),
                      ),
                    ],
                  ),
                ),

                // ==================================================
                // CONTENU
                // ==================================================

                Expanded(
                  child: _isLoading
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
                              _loadUsers,
                          child:
                              SingleChildScrollView(
                            physics:
                                const AlwaysScrollableScrollPhysics(),
                            padding:
                                const EdgeInsets.fromLTRB(
                              14,
                              14,
                              14,
                              30,
                            ),
                            child:
                                Column(
                              crossAxisAlignment:
                                  CrossAxisAlignment
                                      .start,
                              children: [
                                // ======================================
                                // SUMMARY
                                // ======================================

                                Row(
                                  children: [
                                    Expanded(
                                      child:
                                          _buildSummaryCard(
                                        'Total Users',
                                        _users
                                            .length
                                            .toString(),
                                        Icons
                                            .people_outline,
                                        _blue,
                                      ),
                                    ),

                                    const SizedBox(
                                      width: 8,
                                    ),

                                    Expanded(
                                      child:
                                          _buildSummaryCard(
                                        'Active',
                                        _users
                                            .where(
                                              (user) =>
                                                  user['status'] !=
                                                  'suspended',
                                            )
                                            .length
                                            .toString(),
                                        Icons
                                            .check_circle_outline,
                                        _green,
                                      ),
                                    ),

                                    const SizedBox(
                                      width: 8,
                                    ),

                                    Expanded(
                                      child:
                                          _buildSummaryCard(
                                        'Suspended',
                                        _users
                                            .where(
                                              (user) =>
                                                  user['status'] ==
                                                  'suspended',
                                            )
                                            .length
                                            .toString(),
                                        Icons
                                            .pause_circle_outline,
                                        _orange,
                                      ),
                                    ),
                                  ],
                                ),

                                const SizedBox(
                                  height: 18,
                                ),

                                const Text(
                                  'All Accounts',
                                  style:
                                      TextStyle(
                                    color:
                                        _text,
                                    fontSize:
                                        16,
                                    fontWeight:
                                        FontWeight
                                            .bold,
                                  ),
                                ),

                                const SizedBox(
                                  height: 4,
                                ),

                                const Text(
                                  'Manage user access and account status.',
                                  style:
                                      TextStyle(
                                    color:
                                        _secondary,
                                    fontSize:
                                        10,
                                  ),
                                ),

                                const SizedBox(
                                  height: 14,
                                ),

                                if (_users.isEmpty)
                                  _buildEmptyState()
                                else
                                  ..._users.map(
                                    _buildUserCard,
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

  // ============================================================
  // SUMMARY CARD
  // ============================================================

  Widget _buildSummaryCard(
    String title,
    String value,
    IconData icon,
    Color color,
  ) {
    return Container(
      padding:
          const EdgeInsets.all(10),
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
            width: 28,
            height: 28,
            decoration:
                BoxDecoration(
              color:
                  color.withValues(
                alpha:
                    0.10,
              ),
              borderRadius:
                  BorderRadius.circular(
                8,
              ),
            ),
            child:
                Icon(
              icon,
              size: 15,
              color:
                  color,
            ),
          ),

          const SizedBox(
            height: 7,
          ),

          Text(
            value,
            style:
                const TextStyle(
              color:
                  _text,
              fontSize:
                  17,
              fontWeight:
                  FontWeight.w800,
            ),
          ),

          const SizedBox(
            height: 2,
          ),

          Text(
            title,
            maxLines:
                1,
            overflow:
                TextOverflow.ellipsis,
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
    );
  }

  // ============================================================
  // EMPTY STATE
  // ============================================================

  Widget _buildEmptyState() {
    return Container(
      width: double.infinity,
      padding:
          const EdgeInsets.all(30),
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
          const Column(
        children: [
          Icon(
            Icons.people_outline,
            size:
                50,
            color:
                Colors.black26,
          ),
          SizedBox(
            height: 12,
          ),
          Text(
            'No users found',
            style:
                TextStyle(
              color:
                  _text,
              fontSize:
                  16,
              fontWeight:
                  FontWeight.bold,
            ),
          ),
          SizedBox(
            height: 5,
          ),
          Text(
            'There are currently no user accounts.',
            textAlign:
                TextAlign.center,
            style:
                TextStyle(
              color:
                  _secondary,
              fontSize:
                  11,
            ),
          ),
        ],
      ),
    );
  }
}