import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'serviqo_ui.dart';
import 'service_glyphs.dart';

/// A handheld-width page shell shared by Modules 2–5: reference header (back
/// square, optional centred title, badge pill or action), optional segmented
/// progress, scrolling body, pinned footer and optional bottom navigation.
class MobilePage extends StatelessWidget {
  final String title;
  final Widget child;
  final Widget? footer;
  final VoidCallback? onBack;
  final int? step;
  final int steps;
  final String? badge;
  final IconData? badgeIcon;
  final bool centerTitle;
  final Widget? trailing;
  final Widget? bottomNav;
  final bool showHeader;
  final bool showBack;
  const MobilePage(
      {super.key,
      required this.title,
      required this.child,
      this.footer,
      this.onBack,
      this.step,
      this.steps = 6,
      this.badge,
      this.badgeIcon,
      this.centerTitle = false,
      this.trailing,
      this.bottomNav,
      this.showHeader = true,
      this.showBack = true});

  @override
  Widget build(BuildContext context) {
    final canGoBack =
        showBack && (onBack != null || Navigator.of(context).canPop());
    return Theme(
        data: moduleTheme(Theme.of(context)),
        child: Scaffold(
            backgroundColor: AppColors.background,
            bottomNavigationBar: bottomNav,
            body: SafeArea(
                bottom: bottomNav == null,
                child: Center(
                    child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 480),
                        child: LayoutBuilder(
                            builder: (context, box) => Column(children: [
                                  if (showHeader)
                                    Padding(
                                        padding: const EdgeInsets.fromLTRB(
                                            Sq.gutter, 10, Sq.gutter, 0),
                                        child: SqTopBar(
                                            showBack: canGoBack,
                                            onBack: onBack,
                                            title: centerTitle ? title : null,
                                            trailing: trailing ??
                                                (badge == null
                                                    ? null
                                                    : SqBadgePill(
                                                        label: badge!,
                                                        icon: badgeIcon)))),
                                  if (step != null)
                                    Padding(
                                        padding: const EdgeInsets.fromLTRB(
                                            Sq.gutter, 14, Sq.gutter, 0),
                                        child: SqStepBar(
                                            steps: steps, current: step!)),
                                  Expanded(child: child),
                                  if (footer != null)
                                    ConstrainedBox(
                                        constraints: BoxConstraints(
                                            maxHeight: box.maxHeight * .40),
                                        child: SingleChildScrollView(
                                            padding: const EdgeInsets.fromLTRB(
                                                Sq.gutter, 10, Sq.gutter, 14),
                                            child: footer!)),
                                ])))))));
  }

  /// Scoped to Modules 2–5; Module 1 keeps its existing theme.
  static ThemeData moduleTheme(ThemeData base) => base.copyWith(
      textTheme: base.textTheme.copyWith(
          titleLarge: base.textTheme.titleLarge?.copyWith(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: AppColors.navy900),
          titleMedium: base.textTheme.titleMedium?.copyWith(
              fontSize: 17,
              fontWeight: FontWeight.w600,
              color: AppColors.navy900),
          bodyMedium: base.textTheme.bodyMedium
              ?.copyWith(color: AppColors.textSecondary, height: 1.5),
          bodySmall: base.textTheme.bodySmall
              ?.copyWith(color: AppColors.textSecondary, fontSize: 12)),
      colorScheme: base.colorScheme.copyWith(
          onSurface: AppColors.navy900,
          onSurfaceVariant: AppColors.textSecondary,
          outline: AppColors.border),
      iconTheme: const IconThemeData(color: AppColors.navy600, size: 22),
      dividerTheme:
          const DividerThemeData(color: AppColors.border, thickness: 1),
      textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(
              foregroundColor: AppColors.cyan700,
              minimumSize: const Size(48, 48),
              textStyle: base.textTheme.labelLarge
                  ?.copyWith(fontWeight: FontWeight.w600))),
      outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.navy600,
              backgroundColor: Colors.white,
              side: const BorderSide(color: AppColors.border),
              minimumSize: const Size(48, 48),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)))),
      switchTheme: SwitchThemeData(
          trackOutlineColor: WidgetStateProperty.resolveWith((states) => states.contains(WidgetState.selected) ? AppColors.cyan500 : const Color(0xFFD3D8EE)),
          trackColor: WidgetStateProperty.resolveWith((states) => states.contains(WidgetState.selected) ? AppColors.cyan500 : const Color(0xFFDDE1F2)),
          thumbColor: const WidgetStatePropertyAll(Colors.white)),
      chipTheme: base.chipTheme.copyWith(backgroundColor: AppColors.navy50, selectedColor: AppColors.navy600, checkmarkColor: Colors.white, side: const BorderSide(color: AppColors.border), shape: const StadiumBorder(), padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8), labelStyle: base.textTheme.bodyMedium?.copyWith(color: AppColors.navy600, fontWeight: FontWeight.w600)),
      inputDecorationTheme: base.inputDecorationTheme.copyWith(contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15), labelStyle: const TextStyle(color: AppColors.navy900, fontSize: 14, fontWeight: FontWeight.w600), floatingLabelStyle: const TextStyle(color: AppColors.navy600, fontSize: 15, fontWeight: FontWeight.w600), prefixIconColor: AppColors.navy600, suffixIconColor: AppColors.navy600, border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AppColors.border)), enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AppColors.border)), focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AppColors.navy600, width: 1.5)), errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AppColors.error)), focusedErrorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AppColors.error, width: 1.5))));
}

/// Segmented progress used by the setup and posting wizards.
class SqStepBar extends StatelessWidget {
  final int steps;
  final int current;
  const SqStepBar({super.key, required this.steps, required this.current});
  @override
  Widget build(BuildContext context) => Semantics(
      label: 'Step $current of $steps',
      child: Row(
          children: List.generate(
              steps,
              (i) => Expanded(
                  child: Container(
                      height: 4,
                      margin: EdgeInsets.only(right: i < steps - 1 ? 6 : 0),
                      decoration: BoxDecoration(
                          color: i < current
                              ? AppColors.navy600
                              : const Color(0xFFDCE0F2),
                          borderRadius: BorderRadius.circular(2)))))));
}

/// Scrollable body with the reference gutter.
class PageBody extends StatelessWidget {
  final List<Widget> children;
  final Future<void> Function()? onRefresh;
  final EdgeInsetsGeometry padding;
  const PageBody(
      {super.key,
      required this.children,
      this.onRefresh,
      this.padding = const EdgeInsets.fromLTRB(Sq.gutter, 18, Sq.gutter, 24)});
  @override
  Widget build(BuildContext context) {
    final list = ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: padding,
        children: children);
    return onRefresh == null
        ? list
        : RefreshIndicator(
            color: AppColors.navy600, onRefresh: onRefresh!, child: list);
  }
}

class SurfaceCard extends StatelessWidget {
  final Widget child;
  const SurfaceCard({super.key, required this.child});
  @override
  Widget build(BuildContext context) => SqCard(child: child);
}

/// Category/skill tile: icon box, label, teal selected state with a check.
class SelectionTile extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final bool dense;
  final VoidCallback onTap;
  final String? glyphCategory;
  const SelectionTile(
      {super.key,
      required this.label,
      required this.icon,
      required this.selected,
      this.dense = false,
      required this.onTap,
      this.glyphCategory});
  @override
  Widget build(BuildContext context) => Semantics(
      selected: selected,
      button: true,
      child: Material(
          color: selected ? AppColors.cyan50 : AppColors.surface,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(
                  color: selected ? AppColors.cyan500 : AppColors.border,
                  width: selected ? 1.4 : 1)),
          child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(16),
              child: Stack(children: [
                Container(
                  constraints: BoxConstraints(minHeight: dense ? 62 : 84),
                  padding: EdgeInsets.fromLTRB(
                      dense ? 12 : 12, 10, dense ? 10 : 10, 10),
                  child: Row(children: [
                    if (glyphCategory != null)
                      ServiceGlyphBox(
                          category: glyphCategory!,
                          size: 48,
                          selected: selected)
                    else if (dense)
                      Icon(icon, size: 24, color: AppColors.navy600)
                    else
                      ModuleIcon(icon: icon, selected: selected, size: 48),
                    const SizedBox(width: 12),
                    Expanded(
                        child: Text(label,
                            style: TextStyle(
                                color: AppColors.navy900,
                                fontSize: dense ? 13.5 : 15,
                                height: 1.3,
                                fontWeight: dense
                                    ? FontWeight.w500
                                    : FontWeight.w700))),
                    if (dense) ...[
                      const SizedBox(width: 6),
                      SqCheckIndicator(selected: selected, size: 22),
                    ],
                  ]),
                ),
                if (!dense && selected)
                  const Positioned(
                      top: 8,
                      right: 8,
                      child: SqCheckIndicator(selected: true, size: 20)),
              ]))));
}

class ModuleIcon extends StatelessWidget {
  final IconData icon;
  final bool selected;
  final double size;
  const ModuleIcon(
      {super.key, required this.icon, this.selected = false, this.size = 48});
  @override
  Widget build(BuildContext context) =>
      SqIconBox(icon: icon, size: size, teal: selected);
}

class ModuleInfo extends StatelessWidget {
  final String text;
  final IconData icon;
  const ModuleInfo(
      {super.key, required this.text, this.icon = Icons.info_outline_rounded});
  @override
  Widget build(BuildContext context) => SqInfoBanner(text: text, icon: icon);
}

class DashedPanel extends StatelessWidget {
  final Widget child;
  final Color color;
  final Color borderColor;
  final EdgeInsetsGeometry padding;
  const DashedPanel(
      {super.key,
      required this.child,
      this.color = AppColors.cyan50,
      this.borderColor = AppColors.cyan500,
      this.padding = const EdgeInsets.all(20)});
  @override
  Widget build(BuildContext context) => CustomPaint(
      foregroundPainter: _DashedOutline(borderColor),
      child: Container(
          width: double.infinity,
          padding: padding,
          decoration: BoxDecoration(
              color: color, borderRadius: BorderRadius.circular(16)),
          child: child));
}

class _DashedOutline extends CustomPainter {
  final Color color;
  _DashedOutline(this.color);
  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..addRRect(RRect.fromRectAndRadius(
          Offset.zero & size, const Radius.circular(16)));
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    for (final metric in path.computeMetrics()) {
      for (double offset = 0; offset < metric.length; offset += 9) {
        canvas.drawPath(
            metric.extractPath(offset, (offset + 5).clamp(0, metric.length)),
            paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedOutline oldDelegate) =>
      oldDelegate.color != color;
}

/// Native empty-state illustration, independent of image assets.
class ModuleEmptyArtwork extends StatelessWidget {
  final bool reviews;
  const ModuleEmptyArtwork({super.key, this.reviews = false});
  @override
  Widget build(BuildContext context) =>
      SqEmptyArt(kind: reviews ? SqArtKind.review : SqArtKind.clipboard);
}

/// Centred empty state: illustration, title, message.
class SqEmptyState extends StatelessWidget {
  final SqArtKind art;
  final String title;
  final String message;
  const SqEmptyState(
      {super.key,
      required this.art,
      required this.title,
      required this.message});
  @override
  Widget build(BuildContext context) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Column(children: [
        SqEmptyArt(kind: art),
        const SizedBox(height: 18),
        Text(title,
            textAlign: TextAlign.center,
            style: const TextStyle(
                fontSize: 23,
                height: 1.25,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.4,
                color: AppColors.navy900)),
        const SizedBox(height: 10),
        Text(message,
            textAlign: TextAlign.center,
            style: const TextStyle(
                fontSize: 15.5, height: 1.5, color: AppColors.textSecondary)),
      ]));
}
