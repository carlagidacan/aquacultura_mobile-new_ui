import 'package:flutter/material.dart';
import '../screens/notification_page.dart';
import '../config/theme.dart';

class CustomAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final List<Widget>? actions;
  final Widget? leading;
  final bool centerTitle;
  final Color? backgroundColor;
  final VoidCallback? onRefresh;
  final bool showRefreshButton;
  final bool showNotificationButton;

  const CustomAppBar({
    Key? key,
    required this.title,
    this.actions,
    this.leading,
    this.centerTitle = true,
    this.backgroundColor,
    this.onRefresh,
    this.showRefreshButton = true,
    this.showNotificationButton = true,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    
    // Build default actions
    List<Widget> defaultActions = [];
    
    if (showRefreshButton && onRefresh != null) {
      defaultActions.add(
        IconButton(
          icon: const Icon(Icons.refresh),
          onPressed: onRefresh,
          tooltip: 'Refresh',
          color: theme.appBarTheme.foregroundColor ?? colorScheme.onPrimary,
        ),
      );
    }
    
    if (showNotificationButton) {
      defaultActions.add(
        IconButton(
          icon: Image.asset(
            'assets/notif.png',
            width: 24,
            height: 24,
            color: theme.appBarTheme.foregroundColor ?? colorScheme.onPrimary,
          ),
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const NotificationScreen(),
              ),
            );
          },
          tooltip: 'Notifications',
        ),
      );
    }
    
    // Combine default actions with custom actions
    final List<Widget> allActions = [...defaultActions, ...(actions ?? [])];
    
    return AppBar(
      title: Text(
        title,
        style: TextStyle(
          fontWeight: FontWeight.bold,
          color: theme.appBarTheme.foregroundColor ?? colorScheme.onPrimary,
        ),
      ),
      backgroundColor: backgroundColor ?? theme.appBarTheme.backgroundColor ?? theme.primaryColor,
      centerTitle: centerTitle,
      elevation: 0,
      actions: allActions,
      leading: leading,
      flexibleSpace: Container(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: Alignment.topLeft,
            radius: 2.0,
            colors: [
              AppTheme.viking, // Light blue accent
              AppTheme.primaryColor,
            ],
            stops: [0.0, 1.0],
          ),
        ),
      ),
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
}
