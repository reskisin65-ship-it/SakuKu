import 'package:flutter/material.dart';

import 'app_theme.dart';
import '../../features/wallet/data/wallet_format.dart';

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

Color financeCategoryColor(String name) {
  final normalized = name.toLowerCase();
  if (normalized.contains('makan') ||
      normalized.contains('minum') ||
      normalized.contains('restoran') ||
      normalized.contains('kopi')) {
    return AppPalette.orangeBlock;
  }
  if (normalized.contains('transport') ||
      normalized.contains('kendaraan') ||
      normalized.contains('bensin') ||
      normalized.contains('kesehatan') ||
      normalized.contains('obat')) {
    return AppPalette.tealBlock;
  }
  if (normalized.contains('belanja') || normalized.contains('hiburan')) {
    return AppPalette.pinkBlock;
  }
  if (normalized.contains('tagihan') ||
      normalized.contains('listrik') ||
      normalized.contains('pendidikan') ||
      normalized.contains('sekolah')) {
    return AppPalette.lavender;
  }
  return AppPalette.tealBlock;
}

IconData financeWalletIcon(String name, String type) {
  final normalized = name.toLowerCase().replaceAll(RegExp(r'[\s_-]'), '');
  if (normalized.contains('seabank')) {
    return Icons.savings_rounded;
  }
  if (normalized.contains('dana') ||
      normalized.contains('ovo') ||
      normalized.contains('gopay') ||
      normalized.contains('shopeepay') ||
      normalized.contains('linkaja')) {
    return Icons.account_balance_wallet_rounded;
  }
  return switch (type) {
    'bank' => Icons.account_balance_rounded,
    'e_wallet' => Icons.account_balance_wallet_rounded,
    _ => Icons.payments_outlined,
  };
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

class FinanceAppBar extends StatelessWidget implements PreferredSizeWidget {
  const FinanceAppBar({
    super.key,
    required this.title,
    this.showBackButton = false,
    this.actions,
  });

  final String title;
  final bool showBackButton;
  final List<Widget>? actions;

  @override
  Size get preferredSize => const Size.fromHeight(72);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      toolbarHeight: 72,
      leadingWidth: showBackButton ? 68 : null,
      leading: showBackButton
          ? Padding(
              padding: const EdgeInsets.only(left: 16),
              child: IconButton(
                tooltip: 'Kembali',
                onPressed: () => Navigator.maybePop(context),
                style: IconButton.styleFrom(
                  backgroundColor: AppPalette.surface,
                  foregroundColor: AppPalette.ink,
                  side: const BorderSide(color: AppPalette.border),
                  shape: const CircleBorder(),
                ),
                icon: const Icon(Icons.arrow_back_rounded),
              ),
            )
          : null,
      title: Text(title),
      actions: actions,
      centerTitle: showBackButton,
    );
  }
}

class FinanceBrandHeader extends StatelessWidget {
  const FinanceBrandHeader({
    super.key,
    required this.title,
    required this.subtitle,
    required this.backgroundColor,
    this.foregroundColor = AppPalette.ink,
    this.showBackButton = false,
  });

  final String title;
  final String subtitle;
  final Color backgroundColor;
  final Color foregroundColor;
  final bool showBackButton;

  @override
  Widget build(BuildContext context) {
    return ClipPath(
      clipper: FinanceWaveClipper(),
      child: Container(
        width: double.infinity,
        color: backgroundColor,
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (showBackButton) ...[
                  IconButton(
                    tooltip: 'Kembali',
                    onPressed: () => Navigator.maybePop(context),
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: AppPalette.ink,
                      shape: const CircleBorder(),
                    ),
                    icon: const Icon(Icons.arrow_back_rounded),
                  ),
                  const SizedBox(width: 8),
                ],
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: Image.asset(
                    'assets/branding/sakuku-mark.png',
                    width: 44,
                    height: 44,
                    fit: BoxFit.cover,
                    semanticLabel: 'Logo resmi SakuKu',
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  'SakuKu',
                  style: Theme.of(context).textTheme.titleLarge
                      ?.copyWith(fontFamily: 'Rubik', color: foregroundColor),
                ),
              ],
            ),
            const SizedBox(height: 22),
            Text(
              title,
              style: Theme.of(context).textTheme.displaySmall
                  ?.copyWith(color: foregroundColor),
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: foregroundColor.withValues(alpha: 0.85)),
            ),
          ],
        ),
      ),
    );
  }
}

class FinancePinDots extends StatelessWidget {
  const FinancePinDots({super.key, required this.filledCount, this.length = 6});

  final int filledCount;
  final int length;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var index = 0; index < length; index++)
          Container(
            width: 13,
            height: 13,
            margin: const EdgeInsets.symmetric(horizontal: 7),
            decoration: BoxDecoration(
              color: index < filledCount
                  ? AppPalette.primary
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppPalette.primary, width: 1.5),
            ),
          ),
      ],
    );
  }
}

class FinancePinKeypad extends StatelessWidget {
  const FinancePinKeypad({
    super.key,
    required this.onDigit,
    required this.onBackspace,
    this.leadingAction,
  });

  final ValueChanged<String> onDigit;
  final VoidCallback onBackspace;
  final Widget? leadingAction;

  @override
  Widget build(BuildContext context) {
    final keys = <Widget>[
      for (var digit = 1; digit <= 9; digit++)
        OutlinedButton(
          onPressed: () => onDigit('$digit'),
          child: Text(
            '$digit',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
        ),
      leadingAction ?? const SizedBox.shrink(),
      OutlinedButton(
        onPressed: () => onDigit('0'),
        child: Text('0', style: Theme.of(context).textTheme.headlineSmall),
      ),
      IconButton(
        tooltip: 'Hapus digit terakhir',
        onPressed: onBackspace,
        style: IconButton.styleFrom(
          backgroundColor: AppPalette.surfaceHigh,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.small),
          ),
        ),
        icon: const Icon(Icons.backspace_outlined),
      ),
    ];
    return GridView.count(
      crossAxisCount: 3,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 10,
      mainAxisSpacing: 10,
      childAspectRatio: 1.45,
      children: keys,
    );
  }
}

class BudgetProgressSegments extends StatelessWidget {
  const BudgetProgressSegments({
    super.key,
    required this.value,
    required this.color,
  });

  final double value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final progress = value.clamp(0, 1) * 5;
    return Row(
      children: [
        for (var index = 0; index < 5; index++) ...[
          if (index > 0) const SizedBox(width: 4),
          Expanded(
            child: Container(
              height: 12,
              decoration: BoxDecoration(
                color: progress >= index + 1
                    ? color
                    : progress - index >= 0.4
                    ? color.withValues(alpha: 0.5)
                    : AppPalette.surfaceHigh,
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class WalletBalanceBanner extends StatelessWidget {
  const WalletBalanceBanner({
    super.key,
    required this.activeWalletCount,
    required this.balance,
    required this.hidden,
    required this.onToggle,
    required this.onRefresh,
    required this.refreshEnabled,
  });

  final int activeWalletCount;
  final double balance;
  final bool hidden;
  final VoidCallback onToggle;
  final VoidCallback onRefresh;
  final bool refreshEnabled;

  @override
  Widget build(BuildContext context) {
    return ClipPath(
      clipper: FinanceWaveClipper(),
      child: Container(
        width: double.infinity,
        color: AppPalette.tealBlock,
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 42),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Dompet Saya',
                    style: Theme.of(context).textTheme.headlineMedium
                        ?.copyWith(color: Colors.white),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(AppRadius.extraLarge),
                  ),
                  child: Text(
                    '$activeWalletCount Aktif',
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                IconButton(
                  tooltip: 'Muat ulang',
                  onPressed: refreshEnabled ? onRefresh : null,
                  color: Colors.white,
                  icon: const Icon(Icons.refresh_rounded),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Total Saldo Aktif',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Colors.white.withValues(alpha: 0.9),
                        ),
                      ),
                      const SizedBox(height: 6),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          hidden ? hiddenBalance : formatRupiah(balance),
                          style: Theme.of(context).textTheme.displaySmall
                              ?.copyWith(
                                fontSize: 32,
                                height: 36 / 32,
                                letterSpacing: -0.5,
                                color: Colors.white,
                              ),
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: hidden ? 'Tampilkan saldo' : 'Sembunyikan saldo',
                  onPressed: onToggle,
                  color: Colors.white,
                  style: IconButton.styleFrom(
                    backgroundColor: Colors.white.withValues(alpha: 0.16),
                  ),
                  icon: Icon(
                    hidden ? Icons.visibility_off_rounded : Icons.visibility,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class FinanceWaveClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    return Path()
      ..lineTo(0, size.height - 14)
      ..quadraticBezierTo(
        size.width * 0.25,
        size.height - 28,
        size.width * 0.5,
        size.height - 14,
      )
      ..quadraticBezierTo(
        size.width * 0.75,
        size.height,
        size.width,
        size.height - 14,
      )
      ..lineTo(size.width, 0)
      ..close();
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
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
    const destinations = [
      (Icons.home_outlined, Icons.home_rounded, 'Home'),
      (
        Icons.account_balance_wallet_outlined,
        Icons.account_balance_wallet_rounded,
        'Dompet',
      ),
      (Icons.pie_chart_outline_rounded, Icons.pie_chart_rounded, 'Anggaran'),
      (Icons.settings_outlined, Icons.settings_rounded, 'Pengaturan'),
    ];
    const selectedColors = [
      AppPalette.pinkBlock,
      AppPalette.tealBlock,
      AppPalette.orangeBlock,
      AppPalette.lavender,
    ];
    const selectedForegrounds = [
      AppPalette.ink,
      Colors.white,
      AppPalette.ink,
      AppPalette.ink,
    ];
    return SafeArea(
      top: false,
      child: Container(
        key: const ValueKey('finance-navigation-bar'),
        height: 58,
        margin: const EdgeInsets.fromLTRB(16, 8, 16, 8),
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: AppPalette.darkInk,
          borderRadius: BorderRadius.circular(36),
          boxShadow: [
            BoxShadow(
              color: AppPalette.ink.withValues(alpha: 0.16),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          children: [
            for (var index = 0; index < destinations.length; index++)
              Expanded(
                child: Semantics(
                  button: true,
                  selected: selectedIndex == index,
                  label: 'Navigasi ${destinations[index].$3}',
                  child: Tooltip(
                    message: destinations[index].$3,
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(30),
                        onTap: () => onDestinationSelected(index),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 120),
                          curve: Curves.easeOut,
                          decoration: BoxDecoration(
                            color: selectedIndex == index
                                ? selectedColors[index]
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(30),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                selectedIndex == index
                                    ? destinations[index].$2
                                    : destinations[index].$1,
                                size: 19,
                                color: selectedIndex == index
                                    ? selectedForegrounds[index]
                                    : Colors.white70,
                              ),
                              const SizedBox(height: 1),
                              Text(
                                destinations[index].$3,
                                maxLines: 1,
                                style: TextStyle(
                                  color: selectedIndex == index
                                      ? selectedForegrounds[index]
                                      : Colors.white70,
                                  fontSize: 10,
                                  fontWeight: selectedIndex == index
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class SegmentedProgressBar extends StatelessWidget {
  const SegmentedProgressBar({
    super.key,
    required this.value,
    required this.color,
    this.height = 10,
  });

  final double value;
  final Color color;
  final double height;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(height),
      child: SizedBox(
        height: height,
        child: LinearProgressIndicator(
          value: value.clamp(0, 1),
          backgroundColor: AppPalette.surfaceHigh,
          color: color,
          minHeight: height,
        ),
      ),
    );
  }
}

/// Header berwarna untuk pop-up dan halaman form, dengan ikon dalam
/// lingkaran putih dan lingkaran dekoratif halus di sudut kanan.
class AestheticFormHeader extends StatelessWidget {
  const AestheticFormHeader({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.gradient = AppTheme.primaryGradient,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Gradient gradient;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.xLarge),
      child: Container(
        decoration: BoxDecoration(
          gradient: gradient,
          boxShadow: [
            BoxShadow(
              color: AppPalette.pinkBlock.withValues(alpha: 0.28),
              blurRadius: 24,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: Stack(
          children: [
            Positioned(
              right: -34,
              top: -44,
              child: Container(
                width: 128,
                height: 128,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  shape: BoxShape.circle,
                ),
              ),
            ),
            Positioned(
              right: 34,
              bottom: -52,
              child: Container(
                width: 92,
                height: 92,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 22),
              child: Row(
                children: [
                  Container(
                    width: 58,
                    height: 58,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.92),
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.12),
                          blurRadius: 14,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    alignment: Alignment.center,
                    child: Icon(icon, size: 30, color: AppPalette.pinkBlock),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            color: Colors.white,
                            fontFamily: 'Rubik',
                            fontSize: 21,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.2,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          subtitle,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.92),
                            fontSize: 13,
                            height: 1.35,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Tombol simpan gradasi pink dengan bayangan lembut untuk form.
class GradientSubmitButton extends StatelessWidget {
  const GradientSubmitButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
    this.icon = Icons.check_rounded,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !loading;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: enabled ? AppTheme.primaryGradient : null,
        color: enabled ? null : AppPalette.surfaceHigh,
        borderRadius: BorderRadius.circular(999),
        boxShadow: enabled
            ? [
                BoxShadow(
                  color: AppPalette.pinkBlock.withValues(alpha: 0.34),
                  blurRadius: 20,
                  offset: const Offset(0, 10),
                ),
              ]
            : null,
      ),
      child: FilledButton.icon(
        onPressed: enabled ? onPressed : null,
        style: FilledButton.styleFrom(
          backgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(56),
          shape: const StadiumBorder(),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
        ),
        icon: loading
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : Icon(icon, size: 20),
        label: Text(loading ? 'Menyimpan...' : label),
      ),
    );
  }
}

/// Dekorasi field form estetik: ikon kiri dalam nuansa warna, sudut
/// membulat besar, dan garis fokus berwarna.
InputDecoration aestheticFieldDecoration({
  required String label,
  String? hint,
  IconData? icon,
  Color iconColor = AppPalette.tealBlock,
  Widget? suffixIcon,
  String? prefixText,
}) {
  return InputDecoration(
    labelText: label,
    hintText: hint,
    prefixText: prefixText,
    prefixIcon: icon == null
        ? null
        : Padding(
            padding: const EdgeInsets.only(left: 10, right: 4),
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: iconColor.withValues(alpha: 0.13),
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Icon(icon, size: 19, color: iconColor),
            ),
          ),
    prefixIconConstraints: const BoxConstraints(minWidth: 52, minHeight: 44),
    suffixIcon: suffixIcon,
    filled: true,
    fillColor: Colors.white,
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(22),
      borderSide: const BorderSide(color: AppPalette.border),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(22),
      borderSide: const BorderSide(color: AppPalette.border),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(22),
      borderSide: const BorderSide(color: AppPalette.pinkBlock, width: 1.8),
    ),
  );
}
