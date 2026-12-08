import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cricscore_flutter/core/config/app_config.dart';
import 'package:cricscore_flutter/core/constants/app_constants.dart';
import 'package:cricscore_flutter/core/diagnostics/debug_error_collector.dart';
import 'package:cricscore_flutter/core/theme/app_colors.dart';
import 'package:cricscore_flutter/firebase_options.dart';

class DebugInfoScreen extends StatefulWidget {
  const DebugInfoScreen({super.key});

  @override
  State<DebugInfoScreen> createState() => _DebugInfoScreenState();
}

class _DebugInfoScreenState extends State<DebugInfoScreen> {
  void _copyAll() {
    final report = DebugErrorCollector.generateDiagnosticsReport();
    Clipboard.setData(ClipboardData(text: report));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Diagnostics report copied to clipboard!'),
        backgroundColor: AppColors.success,
        duration: Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!kDebugMode) {
      return const Scaffold(
        body: Center(child: Text('Debug info is only available in debug builds.')),
      );
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final user = FirebaseAuth.instance.currentUser;
    final flavor = appFlavor ?? 'dev';
    final appId = flavor == 'prod'
        ? 'com.cricscore.app'
        : (flavor == 'staging' ? 'com.cricscore.app.staging' : 'com.cricscore.app.dev');
    final errors = DebugErrorCollector.errors;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Debug Info'),
        actions: [
          IconButton(
            icon: const Icon(Icons.copy_all),
            tooltip: 'Copy all diagnostics',
            onPressed: _copyAll,
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline),
            tooltip: 'Clear errors',
            onPressed: () {
              setState(() {
                DebugErrorCollector.clear();
              });
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Error log cleared')),
              );
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Banner with Quick Copy
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.lightPrimary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.lightPrimary.withValues(alpha: 0.3)),
            ),
            child: Row(
              children: [
                const Icon(Icons.bug_report_outlined, color: AppColors.lightPrimary, size: 28),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Device Diagnostic Panel',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                      ),
                      Text(
                        'Debug mode only. Not included in release builds.',
                        style: TextStyle(fontSize: 11, color: Colors.grey),
                      ),
                    ],
                  ),
                ),
                FilledButton.icon(
                  onPressed: _copyAll,
                  icon: const Icon(Icons.copy, size: 16),
                  label: const Text('Copy all'),
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Section 1: Build & Environment Info
          _buildCard(
            context,
            isDark,
            title: 'Build & Environment',
            icon: Icons.smartphone,
            items: [
              _item('Flavor', flavor),
              _item('Application ID', appId),
              _item('Version Name', AppConstants.appVersion),
              _item('Version Code', '1'),
              _item('Build / Start Time', DebugErrorCollector.appStartTime.toLocal().toString().split('.').first),
            ],
          ),
          const SizedBox(height: 14),

          // Section 2: Firebase & Google Auth Info
          _buildCard(
            context,
            isDark,
            title: 'Firebase & Google Auth',
            icon: Icons.cloud_outlined,
            items: [
              _item('Firebase Project ID', DefaultFirebaseOptions.currentPlatform.projectId),
              _item('Firebase App ID', DefaultFirebaseOptions.currentPlatform.appId),
              _item('Google serverClientId', AppConfig.googleServerClientId, selectable: true),
              _item('Current UID', user?.uid ?? 'Not signed in', selectable: true),
              _item('Current Email', user?.email ?? 'N/A'),
              _item('Providers', user?.providerData.map((p) => p.providerId).join(', ') ?? 'None'),
            ],
          ),
          const SizedBox(height: 14),

          // Section 3: Navigation & Router
          _buildCard(
            context,
            isDark,
            title: 'Navigation & Router',
            icon: Icons.navigation_outlined,
            items: [
              _item('Current Route', DebugErrorCollector.currentRouterLocation),
              _item('Navigation History', DebugErrorCollector.navigationStack.join(' -> ')),
            ],
          ),
          const SizedBox(height: 14),

          // Section 4: Captured Errors (last 30)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Captured Errors (${errors.length}/30)',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              if (errors.isNotEmpty)
                TextButton(
                  onPressed: () => setState(() => DebugErrorCollector.clear()),
                  child: const Text('Clear'),
                ),
            ],
          ),
          const SizedBox(height: 8),

          if (errors.isEmpty)
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: isDark ? AppColors.darkCard : AppColors.lightCard,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: isDark ? AppColors.darkBorder : AppColors.lightBorder),
              ),
              child: const Center(
                child: Column(
                  children: [
                    Icon(Icons.check_circle_outline, color: AppColors.success, size: 36),
                    SizedBox(height: 8),
                    Text('No errors captured yet', style: TextStyle(fontWeight: FontWeight.bold)),
                    SizedBox(height: 4),
                    Text('Exceptions from Firestore, Google Auth, or Flutter will appear here.',
                        textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: Colors.grey)),
                  ],
                ),
              ),
            )
          else
            ...errors.map((e) => _buildErrorCard(context, isDark, e)),
        ],
      ),
    );
  }

  Widget _buildCard(
    BuildContext context,
    bool isDark, {
    required String title,
    required IconData icon,
    required List<Widget> items,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCard : AppColors.lightCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: isDark ? AppColors.darkBorder : AppColors.lightBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 20, color: AppColors.lightPrimary),
              const SizedBox(width: 8),
              Text(
                title,
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
              ),
            ],
          ),
          const Divider(height: 20),
          ...items,
        ],
      ),
    );
  }

  Widget _item(String label, String value, {bool selectable = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 140,
            child: Text(
              label,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.grey),
            ),
          ),
          Expanded(
            child: selectable
                ? SelectableText(
                    value,
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
                  )
                : Text(
                    value,
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorCard(BuildContext context, bool isDark, CapturedError error) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.destructive.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.destructive.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.destructive.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  error.source.toUpperCase(),
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: AppColors.destructive,
                  ),
                ),
              ),
              Text(
                '${error.timestamp.hour.toString().padLeft(2, '0')}:${error.timestamp.minute.toString().padLeft(2, '0')}:${error.timestamp.second.toString().padLeft(2, '0')}',
                style: const TextStyle(fontSize: 11, color: Colors.grey),
              ),
            ],
          ),
          const SizedBox(height: 6),
          if (error.operation != null || error.path != null) ...[
            Text(
              '${error.operation ?? ''} ${error.path != null ? "(${error.path})" : ""}',
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 2),
          ],
          if (error.code != null || error.type != null) ...[
            Text(
              '${error.type ?? ''} ${error.code != null ? "[Code: ${error.code}]" : ""}',
              style: const TextStyle(fontSize: 11, color: Colors.grey),
            ),
            const SizedBox(height: 2),
          ],
          SelectableText(
            error.message,
            style: const TextStyle(fontSize: 12, color: AppColors.destructive),
          ),
          if (error.stackTrace != null) ...[
            const SizedBox(height: 4),
            Text(
              error.stackTrace!,
              style: const TextStyle(fontSize: 10, color: Colors.grey, fontFamily: 'monospace'),
            ),
          ],
        ],
      ),
    );
  }
}
