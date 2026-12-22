import 'package:flutter/material.dart';

import 'app_theme.dart';

IconData financeCategoryIcon(String name) {
  final normalized = name.toLowerCase();
  if (normalized.contains('makan') ||
      normalized.contains('minum') ||
      normalized.contains('restoran')) {
    return Icons.restaurant_rounded;
  }
  if (normalized.contains('transport') ||
      normalized.contains('kendaraan') ||
      normalized.contains('bensin')) {
    return Icons.directions_car_rounded;
  }
  if (normalized.contains('hiburan') || normalized.contains('kopi')) {
    return Icons.local_cafe_rounded;
  }
  if (normalized.contains('kesehatan') || normalized.contains('obat')) {
    return Icons.health_and_safety_outlined;
  }
  if (normalized.contains('pendidikan') || normalized.contains('sekolah')) {
    return Icons.school_outlined;
  }
  if (normalized.contains('tagihan') || normalized.contains('listrik')) {
    return Icons.bolt_rounded;
  }
  if (normalized.contains('rumah') || normalized.contains('hunian')) {
    return Icons.home_work_outlined;
  }
  if (normalized.contains('belanja')) {
    return Icons.shopping_bag_outlined;
  }
  return Icons.receipt_long_outlined;
}

class FinanceGradientPanel extends StatelessWidget {
  const FinanceGradientPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.borderRadius = AppRadius.large,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        gradient: AppTheme.primaryGradient,
        borderRadius: BorderRadius.circular(borderRadius),
        boxShadow: [
          BoxShadow(
            color: AppPalette.primary.withValues(alpha: 0.2),
            blurRadius: 22,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: child,
    );
  }
}

class FinanceIconBadge extends StatelessWidget {
  const FinanceIconBadge({
    super.key,
    required this.icon,
    this.backgroundColor = AppPalette.lavender,
    this.foregroundColor = AppPalette.primaryDark,
    this.size = 48,
    this.iconSize = 24,
    this.borderRadius,
  });

  final IconData icon;
  final Color backgroundColor;
  final Color foregroundColor;
  final double size;
  final double iconSize;
  final double? borderRadius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: backgroundColor,
        shape: borderRadius == null ? BoxShape.circle : BoxShape.rectangle,
        borderRadius: borderRadius == null
            ? null
            : BorderRadius.circular(borderRadius!),
      ),
      alignment: Alignment.center,
      child: Icon(icon, size: iconSize, color: foregroundColor),
    );
  }
}

class FinanceIllustration extends StatelessWidget {
  const FinanceIllustration({
    super.key,
    this.icon = Icons.account_balance_wallet_rounded,
  });

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 148,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 138,
            height: 138,
            decoration: const BoxDecoration(
              color: AppPalette.lavender,
              shape: BoxShape.circle,
            ),
          ),
          Container(
            width: 112,
            height: 112,
            decoration: BoxDecoration(
              gradient: AppTheme.primaryGradient,
              borderRadius: BorderRadius.circular(36),
              boxShadow: [
                BoxShadow(
                  color: AppPalette.primary.withValues(alpha: 0.2),
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            alignment: Alignment.center,
            child: Icon(icon, size: 58, color: Colors.white),
          ),
          const Positioned(
            left: 28,
            top: 13,
            child: FinanceIconBadge(
              icon: Icons.monetization_on_outlined,
              backgroundColor: AppPalette.peach,
              foregroundColor: AppPalette.peachInk,
              size: 42,
              iconSize: 23,
            ),
          ),
          const Positioned(
            right: 23,
            bottom: 13,
            child: FinanceIconBadge(
              icon: Icons.show_chart_rounded,
              backgroundColor: AppPalette.mint,
              foregroundColor: AppPalette.mintInk,
              size: 42,
              iconSize: 23,
            ),
          ),
        ],
      ),
    );
  }
}

class FinanceEmptyState extends StatelessWidget {
  const FinanceEmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.description,
    this.action,
    this.padding = const EdgeInsets.all(24),
  });

  final IconData icon;
  final String title;
  final String? description;
  final Widget? action;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FinanceIconBadge(
            icon: icon,
            size: 72,
            iconSize: 36,
            backgroundColor: AppPalette.lavenderSoft,
          ),
          const SizedBox(height: 16),
          Text(
            title,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          if (description != null) ...[
            const SizedBox(height: 6),
            Text(
              description!,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: AppPalette.muted),
            ),
          ],
          if (action != null) ...[const SizedBox(height: 16), action!],
        ],
      ),
    );
  }
}

class FinanceSectionHeading extends StatelessWidget {
  const FinanceSectionHeading({super.key, required this.title, this.trailing});

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(title, style: Theme.of(context).textTheme.titleLarge),
        ),
        ?trailing,
      ],
    );
  }
}

class FinanceNavigationBar extends StatelessWidget {
  const FinanceNavigationBar({
    super.key,
    required this.selectedIndex,
    required this.onDestinationSelected,
  });

  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;

  @override
  Widget build(BuildContext context) {
    return NavigationBar(
      selectedIndex: selectedIndex,
      onDestinationSelected: onDestinationSelected,
      destinations: const [
        NavigationDestination(
          icon: Icon(Icons.home_outlined),
          selectedIcon: Icon(Icons.home),
          label: 'Home',
        ),
        NavigationDestination(
          icon: Icon(Icons.account_balance_wallet_outlined),
          selectedIcon: Icon(Icons.account_balance_wallet),
          label: 'Dompet',
        ),
        NavigationDestination(
          icon: Icon(Icons.pie_chart_outline),
          selectedIcon: Icon(Icons.pie_chart),
          label: 'Anggaran',
        ),
        NavigationDestination(
          icon: Icon(Icons.settings_outlined),
          selectedIcon: Icon(Icons.settings),
          label: 'Pengaturan',
        ),
      ],
    );
  }
}

class SegmentedProgressBar extends StatelessWidget {
  const SegmentedProgressBar({
    super.key,
    required this.value,
    required this.color,
    this.segments = 5,
    this.height = 10,
  });

  final double value;
  final Color color;
  final int segments;
  final double height;

  @override
  Widget build(BuildContext context) {
    final progress = (value.clamp(0, 1) * segments).clamp(0, segments);
    return Row(
      children: List.generate(segments, (index) {
        final segmentFill = (progress - index).clamp(0, 1).toDouble();
        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(right: index == segments - 1 ? 0 : 6),
            child: Container(
              height: height,
              decoration: BoxDecoration(
                color: AppPalette.lavenderSoft,
                borderRadius: BorderRadius.circular(height),
              ),
              clipBehavior: Clip.antiAlias,
              child: FractionallySizedBox(
                widthFactor: segmentFill,
                alignment: Alignment.centerLeft,
                child: SizedBox.expand(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: color,
                      borderRadius: BorderRadius.circular(height),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      }),
    );
  }
}
