import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/storage/app_storage.dart';
import '../../../core/theme/app_theme.dart';
import '../../auth/data/auth_api.dart';
import '../../auth/presentation/login_screen.dart';
import '../../contact/presentation/contact_screen.dart';
import '../../orders/presentation/orders_screen.dart';
import '../../returns/presentation/returns_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key, this.onMenuTap, this.onWishlistTap, this.onShopTap});

  final VoidCallback? onMenuTap;
  final VoidCallback? onWishlistTap;
  final VoidCallback? onShopTap;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final AuthApi _authApi = AuthApi();
  late Future<Map<String, dynamic>?> _userFuture;

  @override
  void initState() {
    super.initState();
    _userFuture = _loadUser();
  }

  Future<Map<String, dynamic>?> _loadUser() async {
    if (await AppStorage.readToken() == null) return null;
    try {
      return await _authApi.currentUser();
    } catch (_) {
      return null;
    }
  }

  Future<void> _openLogin() async {
    final signedIn = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
    );
    if (signedIn == true && mounted) setState(() => _userFuture = _loadUser());
  }

  Future<void> _signOut() async {
    await AppStorage.clearSession();
    if (mounted) setState(() => _userFuture = Future.value(null));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(tooltip: 'Open menu', onPressed: widget.onMenuTap, icon: const Icon(Icons.menu_rounded)),
        title: const Text('My account'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          FutureBuilder<Map<String, dynamic>?>(
            future: _userFuture,
            builder: (context, snapshot) {
              final user = snapshot.data;
              final isSignedIn = user != null && user.isNotEmpty;
              final name = [user?['first_name'], user?['last_name']]
                  .where((part) => part != null && part.toString().isNotEmpty)
                  .join(' ');
              return Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
                child: Column(
                  children: [
                    const CircleAvatar(radius: 36, backgroundColor: AppTheme.pageBackground, child: Icon(Icons.person_outline_rounded, size: 36, color: AppTheme.primaryColor)),
                    const SizedBox(height: 12),
                    Text(isSignedIn ? (name.isEmpty ? 'Welcome' : name) : 'Welcome to MediShop', style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    Text(isSignedIn ? '${user['email'] ?? ''}' : 'Sign in to view your orders and account details.', textAlign: TextAlign.center, style: const TextStyle(color: AppTheme.secondaryColor, fontSize: 13)),
                    const SizedBox(height: 14),
                    if (!isSignedIn)
                      FilledButton(onPressed: _openLogin, child: const Text('Sign in or create an account')),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 20),
          _ProfileTile(
            title: 'My orders',
            icon: Icons.receipt_long,
            onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => OrdersScreen(onShopTap: widget.onShopTap))),
          ),
          _ProfileTile(title: 'Wishlist', icon: Icons.favorite_border, onTap: widget.onWishlistTap ?? () => _openStore('/wishlist')),
          _ProfileTile(
            title: 'Returns',
            icon: Icons.assignment_return,
            onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ReturnsScreen())),
          ),
          _ProfileTile(
            title: 'Support',
            icon: Icons.support_agent,
            onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ContactScreen())),
          ),
          const SizedBox(height: 8),
          FutureBuilder<Map<String, dynamic>?>(
            future: _userFuture,
            builder: (context, snapshot) => snapshot.data == null
                ? const SizedBox.shrink()
                : SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: _signOut,
                      icon: const Icon(Icons.logout_rounded),
                      label: const Text('Sign out'),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

Future<void> _openStore(String path) => launchUrl(
      Uri.parse('$kStorefrontUrl$path'),
      mode: LaunchMode.externalApplication,
    );

class _ProfileTile extends StatelessWidget {
  const _ProfileTile({required this.title, required this.icon, required this.onTap});

  final String title;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        leading: Icon(icon, color: AppTheme.primaryColor),
        title: Text(title),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}
