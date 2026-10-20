import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'core/api/storefront_api.dart';
import 'core/animation/app_animations.dart';
import 'core/constants/app_constants.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/brand_mark.dart';
import 'core/widgets/tab_refresh_notifier.dart';
import 'features/about/presentation/about_screen.dart';
import 'features/cart/presentation/cart_screen.dart';
import 'features/contact/presentation/contact_screen.dart';
import 'features/home/presentation/home_screen.dart';
import 'features/profile/presentation/profile_screen.dart';
import 'features/shop/presentation/products_screen.dart';
import 'features/splash/presentation/splash_screen.dart';
import 'features/wishlist/presentation/wishlist_screen.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final TabRefreshNotifier _tabRefresh = TabRefreshNotifier();
  int _index = 0;
  int _cartCount = 0;
  bool _cartLoaded = false;

  Future<void> _loadCartCount() async {
    if (_cartLoaded) return;
    try {
      final cart = await StorefrontApi().getCart();
      if (mounted) setState(() => _cartCount = cart.length);
    } catch (_) {
      // ignore — badge stays at 0 until cart loads
    } finally {
      if (mounted) setState(() => _cartLoaded = true);
    }
  }

  void _openDrawer() => _scaffoldKey.currentState?.openDrawer();

  @override
  void initState() {
    super.initState();
    _loadCartCount();
  }

  void _openAbout() {
    _scaffoldKey.currentState?.closeDrawer();
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => AboutScreen(
        onShopTap: () {
          Navigator.of(context).pop();
          _selectTab(1);
        },
        onContactTap: _openContact,
      ),
    ));
  }

  void _openContact() {
    _scaffoldKey.currentState?.closeDrawer();
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ContactScreen()));
  }

  void _selectTab(int index) {
    setState(() => _index = index);
    // Re-opening a tab re-reads the catalog so backend edits and new uploads
    // show up without restarting the app.
    _tabRefresh.bump();
    _scaffoldKey.currentState?.closeDrawer();
  }

  @override
  Widget build(BuildContext context) {
    final items = [
      HomeScreen(
        onMenuTap: _openDrawer,
        onShopTap: () => _selectTab(1),
        onContactTap: _openContact,
        onWishlistTap: () => _selectTab(2),
        onCartTap: () => _selectTab(3),
        onAccountTap: () => _selectTab(4),
        tabRefresh: _tabRefresh,
      ),
      ProductsScreen(onMenuTap: _openDrawer, onSignInTap: () => _selectTab(4), tabRefresh: _tabRefresh),
WishlistScreen(onMenuTap: _openDrawer, onShopTap: () => _selectTab(1)),
      CartScreen(onMenuTap: _openDrawer, onShopTap: () => _selectTab(1)),
      ProfileScreen(onMenuTap: _openDrawer, onWishlistTap: () => _selectTab(2), onShopTap: () => _selectTab(1)),
    ];

    return Scaffold(
      key: _scaffoldKey,
      body: IndexedStack(index: _index, children: items),
      drawer: _StoreDrawer(
        selectedIndex: _index,
        onSelect: _selectTab,
        onAboutTap: _openAbout,
        onContactTap: _openContact,
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 0, 22, 8),
          child: Container(
            height: 62,
            decoration: BoxDecoration(
              color: AppTheme.secondaryColor,
              borderRadius: BorderRadius.circular(36),
              boxShadow: [
                BoxShadow(
                  color: AppTheme.secondaryColor.withValues(alpha: 0.2),
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _NavButton(icon: Icons.home_rounded, label: 'Home', selected: _index == 0, onTap: () => _selectTab(0)),
                _NavButton(icon: Icons.favorite_border_rounded, label: 'Wishlist', selected: _index == 2, onTap: () => _selectTab(2)),
                _NavButton(icon: Icons.shopping_bag_outlined, label: 'Shop', selected: _index == 1, onTap: () => _selectTab(1)),
                _NavButton(icon: Icons.shopping_cart_outlined, label: 'Cart', selected: _index == 3, onTap: () => _selectTab(3), badge: _cartLoaded ? _cartCount : null),
                _NavButton(icon: Icons.person_outline_rounded, label: 'Account', selected: _index == 4, onTap: () => _selectTab(4)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NavButton extends StatelessWidget {
  const _NavButton({required this.icon, required this.label, required this.selected, required this.onTap, this.badge});

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final int? badge;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: label,
      child: IconButton(
        onPressed: onTap,
        icon: AnimatedScale(
          scale: selected ? 1.08 : 1.0,
          duration: AppMotion.fast,
          curve: Curves.easeOut,
          child: Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: selected ? AppTheme.primaryColor : Colors.transparent,
              shape: BoxShape.circle,
              border: Border.all(
                color: selected ? AppTheme.primaryColor : Colors.white24,
                width: 0.8,
              ),
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Icon(icon, color: Colors.white, size: 21),
                if (badge != null && badge! > 0)
                  Positioned(
                    top: 6,
                    right: 6,
                    child: Container(
                      width: 16,
                      height: 16,
                      decoration: const BoxDecoration(color: Color(0xFFF43F5E), shape: BoxShape.circle),
                      child: Center(
                        child: Text(
                          badge! > 9 ? '9+' : '$badge',
                          style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.w700),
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

class _StoreDrawer extends StatelessWidget {
  const _StoreDrawer({required this.selectedIndex, required this.onSelect, required this.onAboutTap, required this.onContactTap});

  final int selectedIndex;
  final ValueChanged<int> onSelect;
  final VoidCallback onAboutTap;
  final VoidCallback onContactTap;

  @override
  Widget build(BuildContext context) {
    return Drawer(
      backgroundColor: AppTheme.pageBackground,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 24, 16, 28),
              child: const BrandMark(iconSize: 46, textSize: 22),
            ),
            _DrawerItem(icon: Icons.home_outlined, title: 'Home', selected: selectedIndex == 0, onTap: () => onSelect(0)),
            _DrawerItem(icon: Icons.storefront_outlined, title: 'Shop', selected: selectedIndex == 1, onTap: () => onSelect(1)),
            _DrawerItem(icon: Icons.favorite_border_rounded, title: 'Wishlist', selected: selectedIndex == 2, onTap: () => onSelect(2)),
            _DrawerItem(icon: Icons.shopping_cart_outlined, title: 'Cart', selected: selectedIndex == 3, onTap: () => onSelect(3)),
            _DrawerItem(icon: Icons.person_outline, title: 'My account', selected: selectedIndex == 4, onTap: () => onSelect(4)),
            const Divider(indent: 20, endIndent: 20, height: 28),
            _DrawerLink(icon: Icons.info_outline_rounded, title: 'About us', onTap: onAboutTap),
            _DrawerLink(icon: Icons.mail_outline_rounded, title: 'Contact us', onTap: onContactTap),
            const Spacer(),
            const Divider(indent: 20, endIndent: 20),
            ListTile(
              leading: const Icon(Icons.open_in_new_rounded, color: AppTheme.primaryColor),
              title: const Text('Visit Medishop online'),
              onTap: () async {
                Navigator.of(context).pop();
                await launchUrl(Uri.parse(kStorefrontUrl), mode: LaunchMode.externalApplication);
              },
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }
}

class _DrawerItem extends StatelessWidget {
  const _DrawerItem({required this.icon, required this.title, required this.selected, required this.onTap});

  final IconData icon;
  final String title;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      selected: selected,
      selectedTileColor: Colors.white,
      leading: Icon(icon, color: selected ? AppTheme.primaryColor : AppTheme.secondaryColor),
      title: Text(title, style: TextStyle(color: AppTheme.secondaryColor, fontWeight: selected ? FontWeight.w700 : FontWeight.w500)),
      onTap: onTap,
    );
  }
}

class _DrawerLink extends StatelessWidget {
  const _DrawerLink({required this.icon, required this.title, required this.onTap});

  final IconData icon;
  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ListTile(
        leading: Icon(icon, color: AppTheme.secondaryColor),
        title: Text(title, style: const TextStyle(color: AppTheme.secondaryColor)),
        onTap: onTap,
      );
}

class MedishopApp extends StatelessWidget {
  const MedishopApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'MediShop',
      theme: AppTheme.light(),
      home: const SplashScreen(),
    );
  }
}
