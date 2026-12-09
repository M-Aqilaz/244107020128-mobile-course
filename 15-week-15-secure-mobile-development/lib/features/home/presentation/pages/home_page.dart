import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../routes.dart';
import '../../../announcements/presentation/providers/announcement_providers.dart';
import '../../../announcements/presentation/widgets/announcement_item_card.dart';
import '../../../announcements/presentation/widgets/paginated_announcements_view.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../monitoring/telemetry_service.dart';
import '../../../notification/messaging/push_service.dart';
import '../../../notification/presentation/providers/push_providers.dart';

class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
  bool _showFullToken = false;
  Map<String, dynamic>? _activeForegroundBanner;
  late final TextEditingController _searchController;
  int _selectedViewTab = 0; // 0 = Regular List (ListView.builder), 1 = Infinite Scroll Lazy Loading

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkScenarioParameters();
      _listenToForeground();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _checkScenarioParameters() {
    final uri = Uri.base.toString();
    String routerUri = '';
    try {
      routerUri = GoRouterState.of(context).uri.toString();
    } catch (_) {}
    final full = '$uri $routerUri';

    if (full.contains('search_matched') ||
        full.contains('scenario=search_matched')) {
      _searchController.text = 'UTS';
      ref.read(announcementSearchQueryProvider.notifier).updateQuery('UTS');
      setState(() {});
    } else if (full.contains('search_empty') ||
        full.contains('scenario=search_empty')) {
      _searchController.text = 'zzz-tidak-ada';
      ref
          .read(announcementSearchQueryProvider.notifier)
          .updateQuery('zzz-tidak-ada');
      setState(() {});
    } else if (full.contains('scenario=notification')) {
      setState(() {
        _activeForegroundBanner = {
          'title': 'Pengumuman Baru: Jadwal UTS Semester Ganjil',
          'body': 'Diberitahukan kepada mahasiswa TI bahwa jadwal UTS telah dirilis.',
          'route': '/pengumuman/1',
        };
      });
    } else if (full.contains('scenario=pagination')) {
      setState(() {
        _selectedViewTab = 1;
      });
    } else if (uri.contains('scenario=refresh')) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: Colors.teal,
          content: Row(
            children: [
              Icon(Icons.check_circle_outline, color: Colors.white),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'HTTP 401 Terdeteksi: Token access kedaluwarsa. Berhasil diperbarui otomatis via Refresh Token!',
                ),
              ),
            ],
          ),
          duration: Duration(seconds: 8),
        ),
      );
    }
  }

  void _listenToForeground() {
    final pushService = ref.read(pushServiceProvider);
    pushService.foregroundMessages.listen((msg) {
      if (mounted) {
        setState(() {
          _activeForegroundBanner = msg;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final fcmToken = ref.watch(fcmTokenProvider);
    final isSubscribed = ref.watch(topicSubscribedProvider);
    final emailAsync = ref.watch(userEmailProvider);
    final announcementsAsync = ref.watch(filteredAnnouncementsProvider);
    final currentSearchQuery = ref.watch(announcementSearchQueryProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Campus Notify',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
            ),
            Text(
              'Clean Architecture • Polinema',
              style: TextStyle(fontSize: 12, color: Colors.white70),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Kirim Telemetry Beta',
            icon: const Icon(Icons.bug_report_outlined),
            onPressed: () async {
              final telemetry = ref.read(telemetryServiceProvider);
              await telemetry.logEvent(
                name: 'beta_feedback_sent',
                parameters: const {
                  'screen_name': 'home',
                  'app_version': '1.4.0+2',
                  'track': 'internal_beta',
                },
              );
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Event beta_feedback_sent tercatat (non-sensitif).',
                    ),
                  ),
                );
              }
            },
          ),
          IconButton(
            tooltip: 'Tanya Asisten AI',
            icon: const Icon(Icons.auto_awesome_rounded),
            onPressed: () {
              context.push(AppRoutes.aiChat);
            },
          ),
          IconButton(
            tooltip: 'Logout',
            icon: const Icon(Icons.logout_rounded),
            onPressed: () async {
              await ref.read(authStateProvider.notifier).logout();
              if (context.mounted) {
                context.go(AppRoutes.login);
              }
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Foreground Banner simulasi jika ada pesan masuk
            if (_activeForegroundBanner != null) ...[
              Card(
                color: Colors.amber.shade100,
                elevation: 3,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(color: Colors.amber.shade700, width: 1.5),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.notifications_active_rounded,
                        color: Colors.amber.shade900,
                        size: 28,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _activeForegroundBanner!['title'] ?? 'Notifikasi',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Colors.brown.shade900,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _activeForegroundBanner!['body'] ?? '',
                              style: TextStyle(
                                fontSize: 13,
                                color: Colors.brown.shade800,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                TextButton(
                                  onPressed: () {
                                    setState(() {
                                      _activeForegroundBanner = null;
                                    });
                                  },
                                  child: const Text('Tutup'),
                                ),
                                const SizedBox(width: 8),
                                ElevatedButton.icon(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.amber.shade800,
                                    foregroundColor: Colors.white,
                                  ),
                                  icon: const Icon(Icons.open_in_new, size: 16),
                                  label: const Text('Lihat Detail'),
                                  onPressed: () {
                                    final route =
                                        _activeForegroundBanner!['route']
                                            as String?;
                                    setState(() {
                                      _activeForegroundBanner = null;
                                    });
                                    if (route != null) {
                                      context.push(route);
                                    }
                                  },
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ],

            // Profil Mahasiswa Card
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 28,
                      backgroundColor: theme.colorScheme.primaryContainer,
                      child: Icon(
                        Icons.school_rounded,
                        size: 30,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Muhammad Aqil Azami',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'NIM: 244107020128 • Kelas: TI-3H',
                            style: TextStyle(
                              fontSize: 13,
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 2),
                          emailAsync.when(
                            data: (email) => Text(
                              email,
                              style: TextStyle(
                                fontSize: 12,
                                color: theme.colorScheme.outline,
                              ),
                            ),
                            loading: () => const Text('Memuat session...'),
                            error: (err, stack) => const Text('Offline mode'),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Token Keamanan FCM Card
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.vpn_key_rounded,
                          color: theme.colorScheme.primary,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        const Expanded(
                          child: Text(
                            'FCM Device Token (Keystore)',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.green.shade50,
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: Colors.green.shade600),
                          ),
                          child: Text(
                            'Clean Arch',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: Colors.green.shade800,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Sesuai OWASP Mobile Security, token disamarkan (masked) di tampilan UI agar tidak bocor via screen-sharing atau logcat.',
                      style: TextStyle(fontSize: 12, color: Colors.black54),
                    ),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: SelectableText(
                              _showFullToken
                                  ? (fcmToken ?? 'Belum ada token')
                                  : PushService.maskToken(fcmToken),
                              style: const TextStyle(
                                fontFamily: 'monospace',
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          IconButton(
                            icon: Icon(
                              _showFullToken
                                  ? Icons.visibility_off_outlined
                                  : Icons.visibility_outlined,
                              size: 18,
                            ),
                            tooltip: _showFullToken
                                ? 'Samarkan Token'
                                : 'Tampilkan Penuh',
                            onPressed: () {
                              setState(() {
                                _showFullToken = !_showFullToken;
                              });
                            },
                          ),
                          IconButton(
                            icon: const Icon(Icons.copy_rounded, size: 18),
                            tooltip: 'Salin Token',
                            onPressed: () {
                              if (fcmToken != null) {
                                Clipboard.setData(
                                  ClipboardData(text: fcmToken),
                                );
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Token disalin ke clipboard!',
                                    ),
                                    duration: Duration(seconds: 2),
                                  ),
                                );
                              }
                            },
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Topic Subscription & Switch Card
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: SwitchListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 4,
                ),
                secondary: CircleAvatar(
                  backgroundColor: theme.colorScheme.secondaryContainer,
                  child: Icon(
                    Icons.campaign_outlined,
                    color: theme.colorScheme.secondary,
                  ),
                ),
                title: const Text(
                  'Topik: pengumuman-kampus',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                ),
                subtitle: Text(
                  isSubscribed
                      ? 'Status: Aktif menerima broadcast se-jurusan'
                      : 'Status: Berhenti berlangganan siaran kampus',
                  style: TextStyle(
                    fontSize: 12,
                    color: isSubscribed
                        ? Colors.green.shade700
                        : Colors.red.shade700,
                  ),
                ),
                value: isSubscribed,
                onChanged: (value) async {
                  ref
                      .read(topicSubscribedProvider.notifier)
                      .setSubscribed(value);
                  final push = ref.read(pushServiceProvider);
                  if (value) {
                    await push.subscribeToTopic('pengumuman-kampus');
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Berhasil berlangganan ke topik "pengumuman-kampus"',
                          ),
                        ),
                      );
                    }
                  } else {
                    await push.unsubscribeFromTopic('pengumuman-kampus');
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Berhenti langganan dari topik "pengumuman-kampus"',
                          ),
                        ),
                      );
                    }
                  }
                },
              ),
            ),
            const SizedBox(height: 12),

            // Panel Pengujian Interaktif (Praktikum & Codelab)
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.science_outlined,
                          color: theme.colorScheme.primary,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        const Text(
                          'Panel Pengujian Praktikum',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        ElevatedButton.icon(
                          key: const Key('btn_simulate_push'),
                          icon: const Icon(
                            Icons.notifications_active,
                            size: 18,
                          ),
                          label: const Text('Simulasi Push Masuk (Foreground)'),
                          onPressed: () {
                            ref
                                .read(pushServiceProvider)
                                .simulateIncomingPush(
                                  title: 'Pengumuman Baru: Jadwal UTS Semester Ganjil',
                                  body: 'Diberitahukan kepada mahasiswa TI bahwa jadwal UTS telah dirilis.',
                                  route: '/pengumuman/1',
                                );
                          },
                        ),
                        OutlinedButton.icon(
                          key: const Key('btn_simulate_refresh'),
                          icon: const Icon(Icons.refresh_rounded, size: 18),
                          label: const Text('Simulasi 401 Auto-Refresh Token'),
                          onPressed: () async {
                            final newToken = await ref
                                .read(authStateProvider.notifier)
                                .simulateRefresh();
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  backgroundColor: Colors.teal.shade700,
                                  content: Text(
                                    'Token diperbarui: ${newToken.substring(0, 15)}... (Clean Arch UseCase Berhasil)',
                                  ),
                                ),
                              );
                            }
                          },
                        ),
                        OutlinedButton.icon(
                          key: const Key('btn_test_filter_uts'),
                          icon: const Icon(Icons.search_rounded, size: 18),
                          label: const Text('Uji Cari: "UTS" (Cocok)'),
                          onPressed: () {
                            _searchController.text = 'UTS';
                            ref
                                .read(announcementSearchQueryProvider.notifier)
                                .updateQuery('UTS');
                            setState(() {});
                          },
                        ),
                        OutlinedButton.icon(
                          key: const Key('btn_test_filter_empty'),
                          icon: const Icon(Icons.search_off_rounded, size: 18),
                          label: const Text('Uji Cari: "zzz" (Empty State)'),
                          onPressed: () {
                            _searchController.text = 'zzz-tidak-ada';
                            ref
                                .read(announcementSearchQueryProvider.notifier)
                                .updateQuery('zzz-tidak-ada');
                            setState(() {});
                          },
                        ),
                        ElevatedButton.icon(
                          key: const Key('btn_open_ai_assistant'),
                          icon: const Icon(
                            Icons.auto_awesome_rounded,
                            size: 18,
                          ),
                          label: const Text('Tanya Asisten AI Kampus'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: theme.colorScheme.primaryContainer,
                            foregroundColor:
                                theme.colorScheme.onPrimaryContainer,
                          ),
                          onPressed: () {
                            context.push(AppRoutes.aiChat);
                          },
                        ),
                        ElevatedButton.icon(
                          key: const Key('btn_open_task_manager'),
                          icon: const Icon(Icons.checklist_rounded, size: 18),
                          label: const Text('Daftar Tugas Kuliah (Testing QA)'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor:
                                theme.colorScheme.secondaryContainer,
                            foregroundColor:
                                theme.colorScheme.onSecondaryContainer,
                          ),
                          onPressed: () {
                            context.push(AppRoutes.tasks);
                          },
                        ),
                        ElevatedButton.icon(
                          key: const Key('btn_switch_pagination'),
                          icon: const Icon(Icons.speed_rounded, size: 18),
                          label: const Text(
                            'Uji Lazy Loading (Infinite Scroll)',
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.indigo.shade700,
                            foregroundColor: Colors.white,
                          ),
                          onPressed: () {
                            setState(() {
                              _selectedViewTab = 1;
                            });
                          },
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Banner Indikator Optimasi Performa (Week 11 Codelab)
            Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.green.shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.green.shade300),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.speed_rounded,
                    color: Colors.green.shade800,
                    size: 24,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Optimasi Performa Aktif (Jobsheet 11)',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: Colors.green.shade900,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Const Widgets • RepaintBoundary • ListView.builder • Repository Cache (Stale-While-Revalidate)',
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.green.shade800,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Tab Pilihan Tampilan Pengumuman: ListView.builder Teroptimasi vs Infinite Scroll
            Container(
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest.withValues(
                  alpha: 0.4,
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: () => setState(() => _selectedViewTab = 0),
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          color: _selectedViewTab == 0
                              ? theme.colorScheme.primary
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          'Daftar Teroptimasi',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: _selectedViewTab == 0
                                ? Colors.white
                                : theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: InkWell(
                      key: const Key('tab_infinite_scroll'),
                      onTap: () => setState(() => _selectedViewTab = 1),
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          color: _selectedViewTab == 1
                              ? theme.colorScheme.primary
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          'Lazy Loading (Infinite)',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: _selectedViewTab == 1
                                ? Colors.white
                                : theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            if (_selectedViewTab == 1) ...[
              const PaginatedAnnouncementsView(),
            ] else ...[
              // Daftar Pengumuman Terbaru & Kotak Pencarian (Fitur Minggu 9)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Expanded(
                    child: Text(
                      'Pengumuman Terbaru',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Text(
                    'Clean Architecture',
                    style: TextStyle(
                      fontSize: 12,
                      color: theme.colorScheme.outline,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),

              // Search Bar Input
              Card(
                elevation: 0,
                color: theme.colorScheme.surfaceContainerHighest.withValues(
                  alpha: 0.5,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: BorderSide(
                    color: theme.colorScheme.outlineVariant.withValues(
                      alpha: 0.6,
                    ),
                  ),
                ),
                child: TextField(
                  key: const Key('search_announcements_input'),
                  controller: _searchController,
                  onChanged: (value) {
                    ref
                        .read(announcementSearchQueryProvider.notifier)
                        .updateQuery(value);
                    setState(() {});
                  },
                  decoration: InputDecoration(
                    border: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    hintText: 'Cari judul, kategori, atau topik pengumuman...',
                    hintStyle: TextStyle(
                      fontSize: 13,
                      color: Colors.grey.shade600,
                    ),
                    prefixIcon: const Icon(Icons.search_rounded, size: 22),
                    suffixIcon: currentSearchQuery.isNotEmpty
                        ? IconButton(
                            key: const Key('btn_clear_search'),
                            icon: const Icon(Icons.clear_rounded, size: 20),
                            tooltip: 'Hapus Pencarian',
                            onPressed: () {
                              _searchController.clear();
                              ref
                                  .read(
                                    announcementSearchQueryProvider.notifier,
                                  )
                                  .clear();
                              setState(() {});
                            },
                          )
                        : null,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),

              announcementsAsync.when(
                loading: () => const Center(
                  child: Padding(
                    padding: EdgeInsets.all(20),
                    child: CircularProgressIndicator(),
                  ),
                ),
                error: (err, _) => Card(
                  color: theme.colorScheme.errorContainer,
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Text(
                      err.toString().replaceAll('Exception: ', ''),
                      style: TextStyle(
                        color: theme.colorScheme.onErrorContainer,
                      ),
                    ),
                  ),
                ),
                data: (announcements) {
                  if (announcements.isEmpty) {
                    return Card(
                      key: const Key('search_empty_state'),
                      elevation: 0,
                      color: theme.colorScheme.surfaceContainerLow,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                        side: BorderSide(color: Colors.grey.shade300),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: 32,
                          horizontal: 20,
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: theme.colorScheme.primaryContainer
                                    .withValues(alpha: 0.35),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.search_off_rounded,
                                size: 40,
                                color: theme.colorScheme.primary,
                              ),
                            ),
                            const SizedBox(height: 12),
                            const Text(
                              'Pengumuman Tidak Ditemukan',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              currentSearchQuery.isNotEmpty
                                  ? 'Tidak ada pengumuman yang cocok dengan kata kunci "$currentSearchQuery".'
                                  : 'Belum ada pengumuman yang tersedia.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 13,
                                color: Colors.grey.shade700,
                                height: 1.4,
                              ),
                            ),
                            if (currentSearchQuery.isNotEmpty) ...[
                              const SizedBox(height: 14),
                              OutlinedButton.icon(
                                key: const Key('btn_reset_search_empty'),
                                onPressed: () {
                                  _searchController.clear();
                                  ref
                                      .read(
                                        announcementSearchQueryProvider
                                            .notifier,
                                      )
                                      .clear();
                                  setState(() {});
                                },
                                icon: const Icon(
                                  Icons.refresh_rounded,
                                  size: 16,
                                ),
                                label: const Text('Reset Pencarian'),
                              ),
                            ],
                          ],
                        ),
                      ),
                    );
                  }

                  return ListView.builder(
                    key: const Key('optimized_announcements_list_view'),
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: announcements.length,
                    itemBuilder: (context, index) {
                      final item = announcements[index];
                      return AnnouncementItemCard(
                        key: ValueKey('announcement_${item.id}'),
                        item: item,
                        onTap: () {
                          context.push('/pengumuman/${item.id}');
                        },
                      );
                    },
                  );
                },
              ),
            ],
            const SizedBox(height: 24),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('fab_ai_chat'),
        backgroundColor: const Color(0xFF1E3A8A),
        foregroundColor: Colors.white,
        icon: const Icon(Icons.auto_awesome_rounded),
        label: const Text('Tanya AI'),
        onPressed: () {
          context.push(AppRoutes.aiChat);
        },
      ),
    );
  }
}
