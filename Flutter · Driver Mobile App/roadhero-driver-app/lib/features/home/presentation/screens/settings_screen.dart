import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/di/injection_container.dart';
import '../../../home/data/datasources/home_remote_source.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  String _language = 'English';
  bool _pushNotifications = true;
  bool _emailNotifications = false;
  bool _smsNotifications = true;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(AppLocalizations.tr('settings')),
        centerTitle: true,
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppDimensions.md),
        children: [
          // ─── Language ──────────────────────────
          _buildSectionHeader('Language'),
          _buildCard([
            _buildLanguageOption('English', 'en'),
            const Divider(height: 1),
            _buildLanguageOption('አማርኛ', 'am'),
            const Divider(height: 1),
            _buildLanguageOption('Afaan Oromoo', 'om'),
          ]),

          const SizedBox(height: AppDimensions.lg),

          // ─── Notifications ─────────────────────
          _buildSectionHeader(AppLocalizations.tr('notifications')),
          _buildCard([
            _buildToggle(
              'Push Notifications',
              Icons.notifications_outlined,
              _pushNotifications,
              (v) => setState(() => _pushNotifications = v),
            ),
            const Divider(height: 1),
            _buildToggle(
              'Email Notifications',
              Icons.email_outlined,
              _emailNotifications,
              (v) => setState(() => _emailNotifications = v),
            ),
            const Divider(height: 1),
            _buildToggle(
              'SMS Alerts',
              Icons.sms_outlined,
              _smsNotifications,
              (v) => setState(() => _smsNotifications = v),
            ),
          ]),

          const SizedBox(height: AppDimensions.lg),

          // ─── About ─────────────────────────────
          _buildSectionHeader(AppLocalizations.tr('about')),
          _buildCard([
            _buildInfoRow('App Version', '1.0.0'),
            const Divider(height: 1),
            _buildTapRow('Privacy Policy', Icons.shield_outlined, () => _showDummyDialog(context, 'Privacy Policy')),
            const Divider(height: 1),
            _buildTapRow('Terms of Service', Icons.description_outlined, () => _showDummyDialog(context, 'Terms of Service')),
            const Divider(height: 1),
            _buildTapRow('Help & Support', Icons.help_outline, () => _showDummyDialog(context, 'Help & Support')),
          ]),

          const SizedBox(height: AppDimensions.xxl),
        ],
      ),
    );
  }

  void _showDummyDialog(BuildContext context, String title) {
    String content = "Under construction";
    if (title == "Privacy Policy") {
      content = 
          "We take your privacy seriously. RoadHero collects your location data to accurately match you with the nearest breakdown specialists and tow-trucks. We also collect basic vehicle data (plate, make, model) to ensure the garages are prepared to assist you. We do NOT sell your data to any third-party advertisers. All location tracking is suspended immediately when a service request is completed or cancelled.\n\n"
          "Data Deletion: You can request account and data deletion at any time by contacting our support team.";
    } else if (title == "Terms of Service") {
      content = 
          "Welcome to RoadHero! By using our platform, you agree to the following terms:\n\n"
          "1. RoadHero is an intermediary platform connecting drivers in distress with third-party verified mechanics. We do not directly employ the mechanics.\n"
          "2. Service liability (including physical damage during repair) lies strictly with the service provider.\n"
          "3. You agree to pay the prescribed service fees clearly shown in the quoted invoice before the mechanic leaves the site.\n"
          "4. Abuse of the AI Mechanic for non-automotive purposes or spamming service requests may result in instant account termination.";
    } else if (title == "Help & Support") {
      content = 
          "Need Assistance? We are here to help!\n\n"
          "📧 Email: support@roadhero.com\n"
          "📞 Emergency Hotlines: 8000 or +251 911 00 00 00\n\n"
          "For dispute resolution regarding a mechanic, please call our hotline with your Request ID ready. Our team is available 24/7 to guarantee your peace of mind on the road.";
    }

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        content: SingleChildScrollView(
          child: Text(content, style: const TextStyle(height: 1.5)),
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('I Understand', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title) => Padding(
        padding: const EdgeInsets.only(left: 4, bottom: AppDimensions.sm),
        child: Text(
          title,
          style: AppTextStyles.label.copyWith(color: AppColors.textSecondary),
        ),
      );

  Widget _buildCard(List<Widget> children) => Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
          border: Border.all(color: Colors.grey.shade100),
        ),
        child: Column(children: children),
      );

  Widget _buildLanguageOption(String label, String code) {
    final isSelected = (code == 'en' && _language == 'English') ||
        (code == 'am' && _language == 'አማርኛ') ||
        (code == 'om' && _language == 'Afaan Oromoo');

    return ListTile(
      title: Text(label),
      trailing: isSelected
          ? const Icon(Icons.check_circle, color: AppColors.primary, size: 22)
          : Icon(Icons.circle_outlined, color: Colors.grey.shade300, size: 22),
      onTap: () {
        setState(() => _language = label);
        LanguageNotifier().setLanguage(code);
        // Persist to backend (fire-and-forget)
        sl<HomeRemoteSource>().updateSettings({
          'language': code.toUpperCase(),
        }).catchError((_) {});
      },
    );
  }

  Widget _buildToggle(
    String label,
    IconData icon,
    bool value,
    ValueChanged<bool> onChanged,
  ) {
    return ListTile(
      leading: Icon(icon, color: AppColors.primary, size: 22),
      title: Text(label, style: const TextStyle(fontSize: 14)),
      trailing: Switch.adaptive(
        value: value,
        onChanged: onChanged,
        activeTrackColor: AppColors.primary,
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) => ListTile(
        title: Text(label, style: const TextStyle(fontSize: 14)),
        trailing: Text(
          value,
          style: TextStyle(fontSize: 14, color: Colors.grey.shade500),
        ),
      );

  Widget _buildTapRow(String label, IconData icon, VoidCallback onTap) =>
      ListTile(
        leading: Icon(icon, color: Colors.grey.shade600, size: 22),
        title: Text(label, style: const TextStyle(fontSize: 14)),
        trailing: Icon(Icons.chevron_right, color: Colors.grey.shade400),
        onTap: onTap,
      );
}
