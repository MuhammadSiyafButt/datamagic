import 'package:flutter/material.dart';
import 'package:datamagic_lite/data/app_state.dart';
import 'package:datamagic_lite/data/auth_service.dart';
import 'package:datamagic_lite/screens/login_screen.dart';
import 'package:datamagic_lite/theme/app_style.dart';
import 'package:datamagic_lite/widgets/custom_app_bar.dart';
import 'package:datamagic_lite/widgets/empty_state.dart';
import 'package:datamagic_lite/widgets/primary_button.dart';

/// Settings screen with the real user profile, language preference and logout.
///
/// The display name is loaded from SharedPreferences (persisted across
/// restarts) and the Firestore profile. Logging out signs out of Firebase
/// Authentication and returns to the login screen.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _isUrdu = false;
  String _displayName = '—';
  String _email = '—';
  String _initials = '—';
  bool _isLoading = true;

  final AuthService _auth = AuthService();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = AppProvider.of(context).prefs;
    final name = await prefs.loadDisplayName();
    final profile = await _auth.currentProfile();
    if (!mounted) return;
    setState(() {
      _displayName = name ?? profile?.name ?? '—';
      _email = profile?.email ?? '—';
      _initials = _initialsOf(_displayName);
      _isLoading = false;
    });
  }

  String _initialsOf(String name) {
    if (name == '—' || name.isEmpty) return '—';
    final parts = name.trim().split(RegExp(r'\s+'));
    final first = parts.first.isNotEmpty ? parts.first[0] : '';
    final last = parts.length > 1 && parts.last.isNotEmpty ? parts.last[0] : '';
    return (first + last).toUpperCase();
  }

  void _toggleLanguage(bool value) {
    setState(() {
      _isUrdu = value;
    });
  }

  Future<void> _logout(BuildContext context) async {
    final prefs = AppProvider.of(context).prefs;
    await prefs.clearDisplayName();
    await _auth.signOut();
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  void _openPlaceholder(BuildContext context, String title) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => Scaffold(
          appBar: CustomAppBar(title: title),
          body: EmptyState(
            icon: Icons.construction_rounded,
            title: '$title is coming soon',
            subtitle: 'This screen is still being built.',
            button: PrimaryButton(
              text: 'Back to settings',
              onPressed: () => Navigator.pop(context),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: const CustomAppBar(title: 'Settings'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          // Profile
          Container(
            padding: const EdgeInsets.all(18),
            decoration: kPanelDecoration,
            child: Row(
              children: [
                Container(
                  width: 62,
                  height: 62,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    gradient: kPrimaryGradient,
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    _initials,
                    style: const TextStyle(
                      fontFamily: kFontFamily,
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _displayName,
                        style: kTitleStyle,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _email,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: kCaptionStyle,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const _SectionLabel('Account'),
          _Group(
            children: [
              _SettingsTile(
                icon: Icons.folder_open_outlined,
                color: kSkyColor,
                title: 'My datasets',
                onTap: () => Navigator.pop(context),
              ),
              _SettingsTile(
                icon: Icons.lock_outline_rounded,
                color: kAmberColor,
                title: 'Change password',
                onTap: () => _openPlaceholder(context, 'Change password'),
              ),
            ],
          ),

          const _SectionLabel('Preferences'),
          _Group(
            children: [
              _SettingsTile(
                icon: Icons.language_rounded,
                color: kAccentColor,
                title: 'Language',
                subtitle: _isUrdu ? 'اردو' : 'English',
                trailing: Switch(
                  value: _isUrdu,
                  onChanged: _toggleLanguage,
                  activeThumbColor: Colors.white,
                  activeTrackColor: kPrimaryColor,
                ),
                onTap: () => _toggleLanguage(!_isUrdu),
              ),
            ],
          ),

          const _SectionLabel('Support'),
          _Group(
            children: [
              _SettingsTile(
                icon: Icons.info_outline_rounded,
                color: kPrimaryColor,
                title: 'About DataMagic Lite',
                onTap: () => _openPlaceholder(context, 'About'),
              ),
            ],
          ),

          const SizedBox(height: 28),
          SizedBox(
            height: 52,
            child: OutlinedButton.icon(
              onPressed: () => _logout(context),
              icon: const Icon(Icons.logout_rounded, size: 20),
              label: const Text('Log out'),
              style: OutlinedButton.styleFrom(
                foregroundColor: kErrorColor,
                backgroundColor: Colors.white,
                side: BorderSide(color: kErrorColor.withValues(alpha: 0.35)),
                textStyle: const TextStyle(
                  fontFamily: kFontFamily,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
          const Center(
            child: Text('DataMagic Lite  1.0.0', style: kLabelStyle),
          ),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 24, 0, 10),
      child: Text(
        text,
        style: kLabelStyle.copyWith(fontSize: 13, fontWeight: FontWeight.w600),
      ),
    );
  }
}

class _Group extends StatelessWidget {
  final List<Widget> children;
  const _Group({required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: kPanelDecoration,
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) const Divider(height: 1, indent: 66),
            children[i],
          ],
        ],
      ),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback onTap;

  const _SettingsTile({
    required this.icon,
    required this.color,
    required this.title,
    required this.onTap,
    this.subtitle,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, size: 20, color: color),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: kBodyStyle.copyWith(fontWeight: FontWeight.w600),
                  ),
                  if (subtitle != null) Text(subtitle!, style: kCaptionStyle),
                ],
              ),
            ),
            trailing ??
                const Icon(
                  Icons.chevron_right_rounded,
                  color: kTextSecondaryColor,
                ),
          ],
        ),
      ),
    );
  }
}
