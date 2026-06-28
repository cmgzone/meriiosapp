import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../config/app_colors.dart';
import '../../config/brand_colors.dart';
import '../../config/spacing.dart';
import '../../services/auth_service.dart';

class AdminHomeScreen extends StatelessWidget {
  const AdminHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = AuthService.instance.user;
    final tiles = [
      _AdminTile(
        icon: Icons.domain_outlined,
        iconColor: const Color(0xFF6366F1),
        title: 'Domains',
        subtitle: 'Add and remove mail domains',
        onTap: () => context.go('/admin/domains'),
      ),
      _AdminTile(
        icon: Icons.mark_email_unread_outlined,
        iconColor: BrandColors.maroon,
        title: 'Mailboxes',
        subtitle: 'Create, delete, reset passwords',
        onTap: () => context.go('/admin/mailboxes'),
      ),
      _AdminTile(
        icon: Icons.alternate_email,
        iconColor: BrandColors.goldDark,
        title: 'Aliases',
        subtitle: 'Manage forwarding aliases',
        onTap: () => context.go('/admin/aliases'),
      ),
    ];
    return Scaffold(
      appBar: AppBar(title: const Text('Admin console')),
      body: ListView(
        padding: const EdgeInsets.all(Spacing.md),
        children: [
          if (user != null)
            Container(
              margin: const EdgeInsets.only(bottom: Spacing.md),
              padding: const EdgeInsets.all(Spacing.lg),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [BrandColors.primary, BrandColors.primaryDark],
                ),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.shield_outlined,
                    color: Colors.white,
                    size: 28,
                  ),
                  const SizedBox(width: Spacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Signed in as admin',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          user.email,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 12.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ...tiles.map(
            (t) => Card(
              margin: const EdgeInsets.symmetric(
                horizontal: Spacing.xs,
                vertical: Spacing.sm,
              ),
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: Spacing.lg,
                  vertical: Spacing.sm,
                ),
                leading: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: t.iconColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(t.icon, color: t.iconColor, size: 20),
                ),
                title: Text(
                  t.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: Text(
                  t.subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12.5, color: context.appMuted),
                ),
                trailing: Icon(
                  Icons.chevron_right_rounded,
                  color: context.appMutedLight,
                ),
                onTap: t.onTap,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AdminTile {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  _AdminTile({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });
}
