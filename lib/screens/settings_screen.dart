import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/language_service.dart';
import '../services/auth_service.dart';
import '../services/theme_service.dart';
import '../services/biometric_service.dart';
import 'role_selection_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _notificationsEnabled = true;
  bool _emailNotifications = true;
  bool _smsNotifications = false;
  bool _biometricEnabled = false;
  bool _isBiometricHardwareAvailable = false;

  @override
  void initState() {
    super.initState();
    _loadBiometricSettings();
  }

  Future<void> _loadBiometricSettings() async {
    final biometricService = Provider.of<BiometricService>(context, listen: false);
    final isAvailable = await biometricService.isBiometricAvailable();
    final isEnabled = await biometricService.isBiometricEnabled();
    
    if (mounted) {
      setState(() {
        _isBiometricHardwareAvailable = isAvailable;
        _biometricEnabled = isEnabled;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final languageService = Provider.of<LanguageService>(context);
    final themeService = Provider.of<ThemeService>(context);
    final authService = Provider.of<AuthService>(context);
    final user = authService.currentUser;

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          // App Bar
          SliverAppBar.large(
            title: Text(languageService.t('settings')),
          ),

          // Content
          SliverPadding(
            padding: const EdgeInsets.all(16),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                // Profile Section
                Card(
                  elevation: 2,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Stack(
                          children: [
                            CircleAvatar(
                              radius: 40,
                              backgroundColor: Colors.blue.withOpacity(0.1),
                              child: const Icon(
                                Icons.person,
                                size: 40,
                                color: Colors.blue,
                              ),
                            ),
                            Positioned(
                              bottom: 0,
                              right: 0,
                              child: Container(
                                padding: const EdgeInsets.all(4),
                                decoration: BoxDecoration(
                                  color: Theme.of(context).colorScheme.primary,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.camera_alt,
                                  size: 16,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                                Text(
                                  user?.name ?? 'Guest User',
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  user?.email ?? '',
                                  style: TextStyle(
                                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                                    fontSize: 14,
                                  ),
                                ),
                              const SizedBox(height: 8),
                              TextButton.icon(
                                onPressed: () {},
                                icon: const Icon(Icons.edit, size: 16),
                                label: Text(languageService.t('edit')),
                                style: TextButton.styleFrom(
                                  padding: EdgeInsets.zero,
                                  minimumSize: const Size(0, 30),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 24),

                // Language Section
                _buildSectionTitle(languageService.t('language'), context),
                const SizedBox(height: 8),
                Card(
                  elevation: 1,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    children: [
                      _buildLanguageTile('English', 'en', languageService),
                      const Divider(height: 1),
                      _buildLanguageTile('தமிழ்', 'ta', languageService),
                      const Divider(height: 1),
                      _buildLanguageTile('हिन्दी', 'hi', languageService),
                      const Divider(height: 1),
                      _buildLanguageTile('മലയാളം', 'ml', languageService),
                      const Divider(height: 1),
                      _buildLanguageTile('తెలుగు', 'te', languageService),
                      const Divider(height: 1),
                      _buildLanguageTile('ಕನ್ನಡ', 'kn', languageService),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                // App Settings
                _buildSectionTitle(languageService.t('appSettings'), context),
                const SizedBox(height: 8),
                Card(
                  elevation: 1,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    children: [
                      ListTile(
                        leading: Icon(
                          themeService.themeMode == ThemeMode.system
                              ? Icons.brightness_auto
                              : themeService.isDarkMode
                                  ? Icons.dark_mode
                                  : Icons.light_mode,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                        title: Text(languageService.t('theme') ?? 'Theme'),
                        subtitle: Text(
                          themeService.themeMode == ThemeMode.system
                              ? 'Default System'
                              : themeService.isDarkMode
                                  ? 'Dark'
                                  : 'Light',
                        ),
                        trailing: DropdownButton<ThemeMode>(
                          value: themeService.themeMode,
                          underline: Container(),
                          icon: const Icon(Icons.arrow_drop_down),
                          onChanged: (ThemeMode? newValue) {
                            if (newValue != null) {
                              themeService.setThemeMode(newValue);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'Theme changed to ${newValue.toString().split('.').last}',
                                  ),
                                  behavior: SnackBarBehavior.floating,
                                  duration: const Duration(seconds: 1),
                                ),
                              );
                            }
                          },
                          items: const [
                            DropdownMenuItem(
                              value: ThemeMode.system,
                              child: Text('System'),
                            ),
                            DropdownMenuItem(
                              value: ThemeMode.light,
                              child: Text('Light'),
                            ),
                            DropdownMenuItem(
                              value: ThemeMode.dark,
                              child: Text('Dark'),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                // Notifications
                _buildSectionTitle(languageService.t('notifications'), context),
                const SizedBox(height: 8),
                Card(
                  elevation: 1,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    children: [
                      SwitchListTile(
                        title: Text(languageService.t('notifications')),
                        subtitle: Text(languageService.t('enableAllNotifications')),
                        secondary: const Icon(Icons.notifications),
                        value: _notificationsEnabled,
                        onChanged: (value) {
                          setState(() => _notificationsEnabled = value);
                        },
                      ),
                      const Divider(height: 1),
                      SwitchListTile(
                        title: Text(languageService.t('email')),
                        subtitle: Text(languageService.t('receiveEmailNotifications')),
                        secondary: const Icon(Icons.email),
                        value: _emailNotifications,
                        onChanged: _notificationsEnabled
                            ? (value) {
                                setState(() => _emailNotifications = value);
                              }
                            : null,
                      ),
                      const Divider(height: 1),
                      SwitchListTile(
                        title: Text(languageService.t('sms')),
                        subtitle: Text(languageService.t('receiveSmsNotifications')),
                        secondary: const Icon(Icons.message),
                        value: _smsNotifications,
                        onChanged: _notificationsEnabled
                            ? (value) {
                                setState(() => _smsNotifications = value);
                              }
                            : null,
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                // Security & Privacy
                _buildSectionTitle(languageService.t('securityAndPrivacy'), context),
                const SizedBox(height: 8),
                Card(
                  elevation: 1,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    children: [
                      ListTile(
                        leading: const Icon(Icons.lock_outline),
                        title: Text(languageService.t('changePassword')),
                        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                        onTap: () {
                          _showChangePasswordDialog(languageService);
                        },
                      ),
                      const Divider(height: 1),
                      SwitchListTile(
                        title: Text(languageService.t('biometricLogin')),
                        subtitle: Text(_isBiometricHardwareAvailable 
                          ? languageService.t('useFingerprintOrFaceId')
                          : 'Biometrics not available on this device'),
                        secondary: Icon(Icons.fingerprint, 
                          color: _isBiometricHardwareAvailable ? null : Colors.grey),
                        value: _biometricEnabled,
                        onChanged: _isBiometricHardwareAvailable ? (value) async {
                          final biometricService = Provider.of<BiometricService>(context, listen: false);
                          
                          if (value) {
                            // Turning ON: Authenticate first to verify
                            final authenticated = await biometricService.authenticate(
                              reason: 'Verify your identity to enable biometric login',
                            );
                            
                            if (authenticated) {
                              final authService = Provider.of<AuthService>(context, listen: false);
                              await biometricService.setBiometricEnabled(true, user: authService.currentUser);
                              setState(() => _biometricEnabled = true);
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Biometric login enabled')),
                              );
                            }
                          } else {
                            // Turning OFF: Just disable
                            await biometricService.setBiometricEnabled(false);
                            setState(() => _biometricEnabled = false);
                          }
                        } : null,
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: const Icon(Icons.privacy_tip_outlined),
                        title: Text(languageService.t('privacyPolicy')),
                        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                        onTap: () {},
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: const Icon(Icons.description_outlined),
                        title: Text(languageService.t('termsOfService')),
                        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                        onTap: () {},
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                // Other Settings
                _buildSectionTitle(languageService.t('other'), context),
                const SizedBox(height: 8),
                Card(
                  elevation: 1,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    children: [
                      ListTile(
                        leading: const Icon(Icons.help_outline),
                        title: Text(languageService.t('helpAndSupport')),
                        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                        onTap: () {},
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: const Icon(Icons.info_outline),
                        title: Text(languageService.t('about')),
                        subtitle: Text('${languageService.t('version')} 1.0.0'),
                        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                        onTap: () {
                          _showAboutDialog(languageService);
                        },
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: const Icon(Icons.star_outline),
                        title: Text(languageService.t('rateApp')),
                        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                        onTap: () {},
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                // Logout Button
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: OutlinedButton.icon(
                    onPressed: () {
                      _showLogoutDialog(languageService);
                    },
                    icon: const Icon(Icons.logout),
                    label: Text(
                      languageService.t('logout'),
                      style: const TextStyle(fontSize: 16),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.red,
                      side: const BorderSide(color: Colors.red),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 24),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title, BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color: Theme.of(context).colorScheme.primary,
            ),
      ),
    );
  }

  Widget _buildLanguageTile(String name, String code, LanguageService lang) {
    final isSelected = lang.currentLanguage == code;
    
    return ListTile(
      title: Text(
        name,
        style: TextStyle(
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
        ),
      ),
      trailing: isSelected
          ? Icon(
              Icons.check_circle,
              color: Theme.of(context).colorScheme.primary,
            )
          : null,
      onTap: () {
        lang.setLanguage(code);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Language changed to $name'),
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 1),
          ),
        );
      },
    );
  }

  void _showChangePasswordDialog(LanguageService lang) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Change ${lang.t('password')}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              obscureText: true,
              decoration: InputDecoration(
                labelText: 'Current ${lang.t('password')}',
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              obscureText: true,
              decoration: InputDecoration(
                labelText: 'New ${lang.t('password')}',
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              obscureText: true,
              decoration: InputDecoration(
                labelText: 'Confirm ${lang.t('password')}',
                border: const OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(lang.t('cancel')),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Password changed successfully!'),
                  backgroundColor: Colors.green,
                  behavior: SnackBarBehavior.floating,
                ),
              );
            },
            child: Text(lang.t('save')),
          ),
        ],
      ),
    );
  }

  void _showAboutDialog(LanguageService lang) {
    showAboutDialog(
      context: context,
      applicationName: lang.t('app_name'),
      applicationVersion: '1.0.0',
      applicationIcon: Container(
        width: 60,
        height: 60,
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.primary,
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Icon(Icons.health_and_safety, color: Colors.white, size: 30),
      ),
      children: [
        const SizedBox(height: 16),
        const Text(
          'HealthFlow is a comprehensive healthcare management platform designed to connect patients and doctors seamlessly.',
        ),
        const SizedBox(height: 16),
        const Text('© 2026 HealthFlow. All rights reserved.'),
      ],
    );
  }

  void _showLogoutDialog(LanguageService lang) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(lang.t('logout')),
        content: const Text('Are you sure you want to logout?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(lang.t('cancel')),
          ),
          FilledButton(
            onPressed: () async {
              Navigator.pop(context);
              
              // Logout using AuthService
              final authService = Provider.of<AuthService>(context, listen: false);
              await authService.logout();
              
              if (!mounted) return;
              
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(
                  builder: (context) => const RoleSelectionScreen(),
                ),
                (route) => false,
              );
            },
            style: FilledButton.styleFrom(
              backgroundColor: Colors.red,
            ),
            child: Text(lang.t('logout')),
          ),
        ],
      ),
    );
  }
}
