import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Serviqo design kit for Modules 2–5. Measurements follow the approved
/// references (≈393 dp wide): 20 dp gutters, 16 dp card radius, 1 px
/// lavender borders, navy pill CTAs, pale-teal information strips.
class Sq {
  static const double gutter = 20;
  static const double radius = 16;
  static const Color muted = Color(0xFF6B78A8);
  static const Color progressBlue = Color(0xFF1D5FD1);
  static const Color progressBlueBg = Color(0xFFE6EEFC);
  static const Color pendingBg = Color(0xFFE9EBFA);
  static const Color greyBadgeBg = Color(0xFFECEEF5);
  static const Color greyBadge = Color(0xFF5A6690);
  static const Color successGreen = Color(0xFF15803D);
  static const Color successGreenBg = Color(0xFFE3F6EA);
}

class SqText {
  static const pageTitle = TextStyle(
      fontSize: 28,
      height: 1.18,
      fontWeight: FontWeight.w700,
      letterSpacing: -0.6,
      color: AppColors.navy900);
  static const subtitle =
      TextStyle(fontSize: 15, height: 1.45, color: AppColors.textSecondary);
  static const eyebrow =
      TextStyle(fontSize: 15, color: AppColors.textSecondary);
  static const section = TextStyle(
      fontSize: 18,
      height: 1.3,
      fontWeight: FontWeight.w700,
      letterSpacing: -0.2,
      color: AppColors.navy900);
  static const cardTitle = TextStyle(
      fontSize: 16,
      height: 1.3,
      fontWeight: FontWeight.w700,
      letterSpacing: -0.1,
      color: AppColors.navy900);
  static const meta =
      TextStyle(fontSize: 14, height: 1.35, color: AppColors.textSecondary);
  static const label = TextStyle(
      fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.navy900);
  static const caption =
      TextStyle(fontSize: 13, height: 1.35, color: AppColors.textSecondary);
  static const value = TextStyle(
      fontSize: 15,
      height: 1.3,
      fontWeight: FontWeight.w600,
      color: AppColors.navy900);
  static const body =
      TextStyle(fontSize: 15, height: 1.5, color: AppColors.textSecondary);
}

// ─── Header ────────────────────────────────────────────────────────────────
class SqIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  final String tooltip;
  final bool dot;
  const SqIconButton(
      {super.key,
      required this.icon,
      required this.tooltip,
      this.onTap,
      this.dot = false});
  @override
  Widget build(BuildContext context) => Tooltip(
      message: tooltip,
      child: Semantics(
          button: true,
          label: tooltip,
          child: Material(
              color: AppColors.surface,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: const BorderSide(color: AppColors.border)),
              child: InkWell(
                  onTap: onTap,
                  borderRadius: BorderRadius.circular(12),
                  child: SizedBox(
                      width: 44,
                      height: 44,
                      child: Stack(alignment: Alignment.center, children: [
                        Icon(icon, size: 22, color: AppColors.navy900),
                        if (dot)
                          Positioned(
                              top: 10,
                              right: 11,
                              child: Container(
                                  width: 8,
                                  height: 8,
                                  decoration: BoxDecoration(
                                      color: AppColors.cyan500,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                          color: Colors.white, width: 1.5)))),
                      ]))))));
}

class SqBackButton extends StatelessWidget {
  final VoidCallback? onTap;
  const SqBackButton({super.key, this.onTap});
  @override
  Widget build(BuildContext context) => SqIconButton(
      icon: Icons.chevron_left_rounded,
      tooltip: 'Back',
      onTap: onTap ?? () => Navigator.of(context).maybePop());
}

/// The rounded "WORKER SETUP" / "POST A JOB" pill.
class SqBadgePill extends StatelessWidget {
  final String label;
  final IconData? icon;
  const SqBadgePill({super.key, required this.label, this.icon});
  @override
  Widget build(BuildContext context) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      decoration: BoxDecoration(
          color: AppColors.navy50,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: AppColors.border)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (icon != null) ...[
          Icon(icon, size: 17, color: AppColors.navy600),
          const SizedBox(width: 8),
        ],
        Flexible(
            child: Text(label.toUpperCase(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    color: AppColors.navy600,
                    fontSize: 12.5,
                    letterSpacing: .3,
                    fontWeight: FontWeight.w700))),
      ]));
}

class SqTextAction extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  const SqTextAction({super.key, required this.label, this.onTap});
  @override
  Widget build(BuildContext context) => TextButton(
      onPressed: onTap,
      style: TextButton.styleFrom(
          foregroundColor: AppColors.cyan700,
          minimumSize: const Size(48, 44),
          padding: const EdgeInsets.symmetric(horizontal: 4)),
      child: Text(label,
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)));
}

/// Back button, optional centred title and trailing control.
class SqTopBar extends StatelessWidget {
  final String? title;
  final Widget? trailing;
  final bool showBack;
  final VoidCallback? onBack;
  final Widget? leading;
  const SqTopBar(
      {super.key,
      this.title,
      this.trailing,
      this.showBack = true,
      this.onBack,
      this.leading});
  @override
  Widget build(BuildContext context) {
    final lead = leading ??
        (showBack ? SqBackButton(onTap: onBack) : const SizedBox(width: 44));
    return SizedBox(
        height: 48,
        child: Row(children: [
          lead,
          const SizedBox(width: 12),
          Expanded(
              child: title == null
                  ? const SizedBox()
                  : Text(title!,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: AppColors.navy900))),
          const SizedBox(width: 12),
          if (trailing != null)
            ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 44, maxWidth: 220),
                child: Align(
                    alignment: Alignment.centerRight,
                    widthFactor: 1,
                    child: trailing))
          else if (title != null)
            const SizedBox(width: 44),
        ]));
  }
}

class SqPageHeading extends StatelessWidget {
  final String title;
  final String? subtitle;
  final String? eyebrow;
  const SqPageHeading(
      {super.key, required this.title, this.subtitle, this.eyebrow});
  @override
  Widget build(BuildContext context) => Semantics(
      header: true,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (eyebrow != null) ...[
          Text(eyebrow!, style: SqText.eyebrow),
          const SizedBox(height: 4),
        ],
        Text(title, style: SqText.pageTitle),
        if (subtitle != null) ...[
          const SizedBox(height: 8),
          Text(subtitle!, style: SqText.subtitle),
        ],
      ]));
}

class SqSectionHeader extends StatelessWidget {
  final String title;
  final Widget? trailing;
  const SqSectionHeader({super.key, required this.title, this.trailing});
  @override
  Widget build(BuildContext context) => Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(children: [
        Expanded(child: Text(title, style: SqText.section)),
        if (trailing != null) trailing!,
      ]));
}

// ─── Surfaces ──────────────────────────────────────────────────────────────
class SqCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color color;
  final Color borderColor;
  final VoidCallback? onTap;
  final double radius;
  final EdgeInsetsGeometry margin;
  const SqCard(
      {super.key,
      required this.child,
      this.padding = const EdgeInsets.all(16),
      this.color = AppColors.surface,
      this.borderColor = AppColors.border,
      this.onTap,
      this.radius = Sq.radius,
      this.margin = const EdgeInsets.only(bottom: 12)});
  @override
  Widget build(BuildContext context) => Padding(
      padding: margin,
      child: Material(
          color: color,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(radius),
              side: BorderSide(color: borderColor)),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
              onTap: onTap,
              child: Padding(
                  padding: padding,
                  child: SizedBox(width: double.infinity, child: child)))));
}

class SqIconBox extends StatelessWidget {
  final IconData icon;
  final double size;
  final bool teal;
  final bool circle;
  final Color? iconColor;
  const SqIconBox(
      {super.key,
      required this.icon,
      this.size = 44,
      this.teal = false,
      this.circle = false,
      this.iconColor});
  @override
  Widget build(BuildContext context) => Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
          color: teal
              ? AppColors.cyan500.withValues(alpha: .12)
              : AppColors.navy50,
          shape: circle ? BoxShape.circle : BoxShape.rectangle,
          borderRadius: circle ? null : BorderRadius.circular(size * .26)),
      child: Icon(icon,
          size: size * .5,
          color: iconColor ?? (teal ? AppColors.cyan700 : AppColors.navy600)));
}

enum SqTone { teal, blue, lavender, grey, green, red }

class SqStatusBadge extends StatelessWidget {
  final String label;
  final SqTone tone;
  final IconData? icon;
  const SqStatusBadge(
      {super.key, required this.label, required this.tone, this.icon});

  /// Maps job, proposal and tracking statuses to a badge.
  factory SqStatusBadge.forStatus(String status) {
    final key = status.toLowerCase();
    final (label, tone) = switch (key) {
      'open' => ('Open', SqTone.teal),
      'active' || 'in progress' || 'inprogress' => ('In Progress', SqTone.blue),
      'assigned' => ('Assigned', SqTone.blue),
      'completed' => ('Completed', SqTone.green),
      'cancelled' => ('Cancelled', SqTone.red),
      'pending' => ('Pending Review', SqTone.lavender),
      'accepted' => ('Accepted', SqTone.teal),
      'rejected' => ('Not Selected', SqTone.grey),
      _ => (status, SqTone.grey),
    };
    return SqStatusBadge(label: label, tone: tone);
  }

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (tone) {
      SqTone.teal => (const Color(0xFFDDF8F3), AppColors.cyan700),
      SqTone.blue => (Sq.progressBlueBg, Sq.progressBlue),
      SqTone.lavender => (Sq.pendingBg, AppColors.navy500),
      SqTone.grey => (Sq.greyBadgeBg, Sq.greyBadge),
      SqTone.green => (Sq.successGreenBg, Sq.successGreen),
      SqTone.red => (const Color(0xFFFDECEC), AppColors.error),
    };
    return Container(
        padding: EdgeInsets.symmetric(
            horizontal: icon == null ? 12 : 14, vertical: icon == null ? 5 : 8),
        decoration:
            BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (icon != null) ...[
            Icon(icon, size: 18, color: fg),
            const SizedBox(width: 8),
          ],
          Flexible(
              child: Text(label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      color: fg,
                      fontSize: icon == null ? 12.5 : 14,
                      fontWeight: FontWeight.w600))),
        ]));
  }
}

/// Pale-teal informational strip.
class SqInfoBanner extends StatelessWidget {
  final String text;
  final IconData icon;
  final bool circled;
  const SqInfoBanner(
      {super.key,
      required this.text,
      this.icon = Icons.info_outline_rounded,
      this.circled = false});
  @override
  Widget build(BuildContext context) => Container(
      width: double.infinity,
      padding:
          EdgeInsets.symmetric(horizontal: 16, vertical: circled ? 14 : 14),
      decoration: BoxDecoration(
          color: AppColors.cyan50,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.cyan500.withValues(alpha: .35))),
      child: Row(children: [
        if (circled)
          Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                  color: AppColors.cyan500.withValues(alpha: .16),
                  shape: BoxShape.circle),
              child: Icon(icon, size: 21, color: AppColors.cyan700))
        else
          Icon(icon, size: 22, color: AppColors.cyan700),
        SizedBox(width: circled ? 14 : 12),
        Expanded(
            child: Text(text,
                style: const TextStyle(
                    fontSize: 14,
                    height: 1.45,
                    color: AppColors.textSecondary))),
      ]));
}

/// Pale-navy strip used to label sample content honestly.
class SqDemoNotice extends StatelessWidget {
  final String text;
  const SqDemoNotice(
      {super.key,
      this.text =
          'Preview with sample data. Tracking, messages and notifications are not connected to the server yet.'});
  @override
  Widget build(BuildContext context) => Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
          color: AppColors.navy50,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border)),
      child: Row(children: [
        const Icon(Icons.science_outlined, size: 18, color: AppColors.navy500),
        const SizedBox(width: 10),
        Expanded(
            child: Text(text,
                style: const TextStyle(
                    fontSize: 12.5, height: 1.4, color: AppColors.navy500))),
      ]));
}

// ─── Chips & selection ─────────────────────────────────────────────────────
class SqFilterChips<T> extends StatelessWidget {
  final Map<T, String> options;
  final T selected;
  final ValueChanged<T> onSelected;
  const SqFilterChips(
      {super.key,
      required this.options,
      required this.selected,
      required this.onSelected});
  @override
  Widget build(BuildContext context) => SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      clipBehavior: Clip.none,
      child: Row(
          children: options.entries.map((entry) {
        final active = entry.key == selected;
        return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Semantics(
                selected: active,
                button: true,
                child: Material(
                    color: active ? AppColors.navy600 : AppColors.surface,
                    shape: StadiumBorder(
                        side: BorderSide(
                            color:
                                active ? AppColors.navy600 : AppColors.border)),
                    child: InkWell(
                        customBorder: const StadiumBorder(),
                        onTap: () => onSelected(entry.key),
                        child: ConstrainedBox(
                            constraints: const BoxConstraints(
                                minWidth: 64, minHeight: 40),
                            child: Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 18),
                                child: Center(
                                    widthFactor: 1,
                                    child: Text(entry.value,
                                        style: TextStyle(
                                            fontSize: 14.5,
                                            fontWeight: active
                                                ? FontWeight.w600
                                                : FontWeight.w500,
                                            color: active
                                                ? Colors.white
                                                : AppColors.navy900)))))))));
      }).toList()));
}

class SqCheckIndicator extends StatelessWidget {
  final bool selected;
  final double size;
  final bool square;
  const SqCheckIndicator(
      {super.key, required this.selected, this.size = 24, this.square = false});
  @override
  Widget build(BuildContext context) => AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      width: size,
      height: size,
      decoration: BoxDecoration(
          color: selected ? AppColors.cyan500 : Colors.white,
          shape: square ? BoxShape.rectangle : BoxShape.circle,
          borderRadius: square ? BorderRadius.circular(6) : null,
          border: Border.all(
              color: selected ? AppColors.cyan500 : const Color(0xFFC5CBE6),
              width: 1.5)),
      child: selected
          ? Icon(Icons.check_rounded, size: size * .7, color: Colors.white)
          : null);
}

/// Selectable card with an icon box, title, optional subtitle and a check.
class SqSelectCard extends StatelessWidget {
  final String title;
  final String? subtitle;
  final IconData? icon;
  final Widget? leading;
  final bool selected;
  final VoidCallback? onTap;
  final bool showIndicator;
  final EdgeInsetsGeometry padding;
  const SqSelectCard(
      {super.key,
      required this.title,
      this.subtitle,
      this.icon,
      this.leading,
      required this.selected,
      this.onTap,
      this.showIndicator = true,
      this.padding = const EdgeInsets.all(14)});
  @override
  Widget build(BuildContext context) => Semantics(
      selected: selected,
      button: true,
      inMutuallyExclusiveGroup: true,
      child: Material(
          color: selected ? AppColors.cyan50 : AppColors.surface,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: BorderSide(
                  color: selected ? AppColors.cyan500 : AppColors.border,
                  width: selected ? 1.4 : 1)),
          child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(14),
              child: Padding(
                  padding: padding,
                  child: Row(children: [
                    if (leading != null) ...[
                      leading!,
                      const SizedBox(width: 14)
                    ] else if (icon != null) ...[
                      SqIconBox(icon: icon!, teal: selected, size: 44),
                      const SizedBox(width: 14),
                    ],
                    Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                          Text(title,
                              style: const TextStyle(
                                  fontSize: 15,
                                  height: 1.3,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.navy900)),
                          if (subtitle != null) ...[
                            const SizedBox(height: 3),
                            Text(subtitle!, style: SqText.caption),
                          ],
                        ])),
                    if (showIndicator) ...[
                      const SizedBox(width: 10),
                      SqCheckIndicator(selected: selected),
                    ],
                  ])))));
}

// ─── Content rows ──────────────────────────────────────────────────────────
/// Small outlined icon followed by muted text (card metadata).
class SqMetaLine extends StatelessWidget {
  final IconData icon;
  final String text;
  final InlineSpan? emphasis;
  final double gap;
  const SqMetaLine(
      {super.key,
      required this.icon,
      required this.text,
      this.emphasis,
      this.gap = 6});
  @override
  Widget build(BuildContext context) => Padding(
      padding: EdgeInsets.only(bottom: gap),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(icon, size: 18, color: Sq.muted)),
        const SizedBox(width: 10),
        Expanded(
            child: Text.rich(
                TextSpan(
                    text: text, children: [if (emphasis != null) emphasis!]),
                style: SqText.meta)),
      ]));
}

/// Icon box with a small label above a bold value (detail cards).
class SqLabeledValue extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final double valueSize;
  final Widget? trailing;
  final bool tealIcon;
  const SqLabeledValue(
      {super.key,
      required this.icon,
      required this.label,
      required this.value,
      this.valueSize = 16,
      this.trailing,
      this.tealIcon = false});
  @override
  Widget build(BuildContext context) => Row(children: [
        SqIconBox(icon: icon, size: 40, teal: tealIcon),
        const SizedBox(width: 14),
        Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: SqText.caption),
          const SizedBox(height: 2),
          Text(value,
              style: TextStyle(
                  fontSize: valueSize,
                  height: 1.25,
                  fontWeight: FontWeight.w700,
                  letterSpacing: valueSize > 20 ? -0.4 : 0,
                  color: AppColors.navy900)),
        ])),
        if (trailing != null) trailing!,
      ]);
}

/// Two-column row: icon + muted label on the left, bold value on the right.
class SqKeyValueRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final bool divider;
  final bool boxed;
  const SqKeyValueRow(
      {super.key,
      required this.icon,
      required this.label,
      required this.value,
      this.divider = true,
      this.boxed = false});
  @override
  Widget build(BuildContext context) => Container(
      decoration: divider
          ? const BoxDecoration(
              border: Border(bottom: BorderSide(color: AppColors.border)))
          : null,
      padding: const EdgeInsets.symmetric(vertical: 11),
      child: Row(children: [
        if (boxed)
          SqIconBox(icon: icon, size: 34)
        else
          Icon(icon, size: 20, color: AppColors.navy600),
        const SizedBox(width: 12),
        Expanded(flex: 5, child: Text(label, style: SqText.meta)),
        const SizedBox(width: 8),
        Expanded(
            flex: 6,
            child: Text(value,
                style: const TextStyle(
                    fontSize: 14.5,
                    height: 1.3,
                    fontWeight: FontWeight.w600,
                    color: AppColors.navy900))),
      ]));
}

class SqAvatar extends StatelessWidget {
  final String name;
  final double size;
  final Widget? image;
  const SqAvatar({super.key, required this.name, this.size = 56, this.image});
  @override
  Widget build(BuildContext context) {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
    final initials = parts.isEmpty
        ? '?'
        : parts.length == 1
            ? parts.first[0].toUpperCase()
            : '${parts.first[0]}${parts.last[0]}'.toUpperCase();
    return Container(
        width: size,
        height: size,
        clipBehavior: Clip.antiAlias,
        decoration: const BoxDecoration(
            color: Color(0xFFE3E7F8), shape: BoxShape.circle),
        alignment: Alignment.center,
        child: image ??
            Text(size >= 56 && parts.length > 1 ? initials : initials[0],
                style: TextStyle(
                    fontSize: size * .36,
                    fontWeight: FontWeight.w700,
                    color: AppColors.navy600)));
  }
}

/// Small outlined pill such as "View Job →".
class SqPillButton extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final IconData? icon;
  const SqPillButton({super.key, required this.label, this.onTap, this.icon});
  @override
  Widget build(BuildContext context) => Material(
      color: AppColors.surface,
      shape: const StadiumBorder(side: BorderSide(color: AppColors.border)),
      child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 44),
              child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    if (icon != null) ...[
                      Icon(icon, size: 19, color: AppColors.navy600),
                      const SizedBox(width: 8),
                    ],
                    Flexible(
                        child: Text(label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.navy600))),
                    const SizedBox(width: 8),
                    const Icon(Icons.arrow_forward_rounded,
                        size: 18, color: AppColors.navy600),
                  ])))));
}

/// Navy text link with trailing arrow ("Track Job →").
class SqArrowLink extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final Color color;
  const SqArrowLink(
      {super.key,
      required this.label,
      this.onTap,
      this.color = AppColors.navy600});
  @override
  Widget build(BuildContext context) => InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 40),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Flexible(
                child: Text(label,
                    style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: color))),
            const SizedBox(width: 6),
            Icon(Icons.arrow_forward_rounded, size: 19, color: color),
          ])));
}

// ─── Buttons ───────────────────────────────────────────────────────────────
class SqPrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final bool teal;
  final bool arrow;
  final IconData? leadingIcon;
  const SqPrimaryButton(
      {super.key,
      required this.label,
      this.onPressed,
      this.loading = false,
      this.teal = false,
      this.arrow = true,
      this.leadingIcon});
  @override
  Widget build(BuildContext context) {
    final fg = teal ? AppColors.navy900 : Colors.white;
    return Semantics(
        button: true,
        enabled: onPressed != null && !loading,
        child: SizedBox(
            width: double.infinity,
            child: ElevatedButton(
                onPressed: loading ? null : onPressed,
                style: ElevatedButton.styleFrom(
                    backgroundColor:
                        teal ? AppColors.cyan500 : AppColors.navy600,
                    foregroundColor: fg,
                    disabledBackgroundColor: teal
                        ? const Color(0xFF9DEBE0)
                        : const Color(0xFF8A94C8),
                    disabledForegroundColor: fg.withValues(alpha: .9),
                    minimumSize: const Size.fromHeight(54),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 20, vertical: 14),
                    shape: const StadiumBorder(),
                    elevation: 0,
                    shadowColor: Colors.transparent),
                child: loading
                    ? SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                            strokeWidth: 2.5, color: fg))
                    : Row(mainAxisSize: MainAxisSize.min, children: [
                        if (leadingIcon != null) ...[
                          Icon(leadingIcon, size: 22, color: fg),
                          const SizedBox(width: 10),
                        ],
                        Flexible(
                            child: Text(label,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                    fontSize: 16.5,
                                    fontWeight: FontWeight.w700,
                                    color: fg))),
                        if (arrow) ...[
                          const SizedBox(width: 10),
                          Icon(Icons.arrow_forward_rounded,
                              size: 20, color: fg),
                        ],
                      ]))));
  }
}

class SqSecondaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final Color color;
  const SqSecondaryButton(
      {super.key,
      required this.label,
      this.onPressed,
      this.icon,
      this.color = AppColors.navy600});
  @override
  Widget build(BuildContext context) => SizedBox(
      width: double.infinity,
      child: OutlinedButton(
          onPressed: onPressed,
          style: OutlinedButton.styleFrom(
              backgroundColor: AppColors.surface,
              foregroundColor: color,
              minimumSize: const Size.fromHeight(54),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              side: const BorderSide(color: AppColors.border, width: 1.2),
              shape: const StadiumBorder()),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            if (icon != null) ...[
              Icon(icon, size: 21, color: color),
              const SizedBox(width: 10),
            ],
            Flexible(
                child: Text(label,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: color))),
          ])));
}

// ─── Illustrations ─────────────────────────────────────────────────────────
/// Teal rounded square with a navy check, three accent strokes and glow.
class SqSuccessHero extends StatelessWidget {
  final double size;
  const SqSuccessHero({super.key, this.size = 116});
  @override
  Widget build(BuildContext context) => SizedBox(
      width: size * 1.6,
      height: size * 1.55,
      child: Stack(alignment: Alignment.bottomCenter, children: [
        Positioned(
            top: 0,
            child: CustomPaint(
                size: Size(size * .62, size * .32), painter: _BurstPainter())),
        Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
                color: AppColors.cyan500,
                borderRadius: BorderRadius.circular(size * .27),
                boxShadow: [
                  BoxShadow(
                      color: AppColors.cyan500.withValues(alpha: .30),
                      blurRadius: 56,
                      spreadRadius: -2)
                ]),
            child: Icon(Icons.check_rounded,
                size: size * .58, color: AppColors.navy900)),
      ]));
}

class _BurstPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.cyan500
      ..strokeWidth = size.width * .075
      ..strokeCap = StrokeCap.round;
    final w = size.width, h = size.height;
    canvas.drawLine(Offset(w * .5, 0), Offset(w * .5, h * .55), paint);
    canvas.drawLine(Offset(w * .08, h * .28), Offset(w * .28, h * .78), paint);
    canvas.drawLine(Offset(w * .92, h * .28), Offset(w * .72, h * .78), paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

enum SqArtKind { document, clipboard, review, conversation, history, bell }

/// Line illustration on a soft lavender blob with teal accent strokes.
class SqEmptyArt extends StatelessWidget {
  final SqArtKind kind;
  final double width;
  const SqEmptyArt({super.key, required this.kind, this.width = 230});
  @override
  Widget build(BuildContext context) => SizedBox(
      width: width,
      height: width * .78,
      child: CustomPaint(painter: _EmptyArtPainter(kind)));
}

class _EmptyArtPainter extends CustomPainter {
  final SqArtKind kind;
  _EmptyArtPainter(this.kind);
  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 230;
    canvas.save();
    canvas.scale(s);
    final blob = Paint()..color = AppColors.navy50;
    canvas.drawPath(
        Path()
          ..moveTo(40, 120)
          ..cubicTo(20, 70, 60, 25, 110, 30)
          ..cubicTo(150, 10, 205, 40, 195, 90)
          ..cubicTo(215, 130, 175, 165, 120, 160)
          ..cubicTo(75, 170, 50, 155, 40, 120)
          ..close(),
        blob);
    final dot = Paint()..color = const Color(0xFFD6DBF3);
    canvas.drawCircle(const Offset(26, 104), 5, dot);
    canvas.drawCircle(const Offset(206, 118), 4.5, dot);
    canvas.drawCircle(const Offset(150, 18), 3.5, dot);
    canvas.drawOval(
        Rect.fromCenter(center: const Offset(118, 172), width: 110, height: 10),
        Paint()..color = const Color(0xFFE4E7F4));
    final navy = Paint()
      ..color = AppColors.navy600
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final soft = Paint()
      ..color = const Color(0xFF7B88C9)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.4
      ..strokeCap = StrokeCap.round;
    final teal = Paint()
      ..color = AppColors.cyan500
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.6
      ..strokeCap = StrokeCap.round;
    final fill = Paint()..color = Colors.white;
    void burst(Offset o) {
      canvas.drawLine(o, o + const Offset(4, 14), teal);
      canvas.drawLine(o + const Offset(18, 4), o + const Offset(16, 18), teal);
      canvas.drawLine(
          o + const Offset(-14, 14), o + const Offset(-3, 21), teal);
    }

    void bubble(Offset o) {
      final r = RRect.fromRectAndRadius(
          Rect.fromLTWH(o.dx, o.dy, 56, 38), const Radius.circular(9));
      canvas.drawRRect(r, fill);
      canvas.drawRRect(r, soft);
      canvas.drawPath(
          Path()
            ..moveTo(o.dx + 14, o.dy + 38)
            ..lineTo(o.dx + 12, o.dy + 50)
            ..lineTo(o.dx + 26, o.dy + 38),
          soft);
      final d = Paint()..color = const Color(0xFF7B88C9);
      for (var i = 0; i < 3; i++) {
        canvas.drawCircle(Offset(o.dx + 17 + i * 11, o.dy + 19), 3.3, d);
      }
    }

    switch (kind) {
      case SqArtKind.clipboard:
        final board = RRect.fromRectAndRadius(
            const Rect.fromLTWH(78, 42, 70, 92), const Radius.circular(10));
        canvas.drawRRect(board, fill);
        canvas.drawRRect(board, navy);
        final clip = RRect.fromRectAndRadius(
            const Rect.fromLTWH(98, 34, 30, 16), const Radius.circular(6));
        canvas.drawRRect(clip, fill);
        canvas.drawRRect(clip, navy);
        for (final y in [72.0, 86.0]) {
          canvas.drawLine(Offset(92, y), Offset(134, y), soft);
        }
        canvas.drawLine(const Offset(92, 100), const Offset(114, 100), soft);
        canvas.drawCircle(const Offset(146, 128), 20, fill);
        canvas.drawCircle(const Offset(146, 128), 20, teal);
        canvas.drawLine(const Offset(146, 118), const Offset(146, 138), teal);
        canvas.drawLine(const Offset(136, 128), const Offset(156, 128), teal);
        burst(const Offset(160, 30));
      case SqArtKind.document:
      case SqArtKind.history:
        bubble(const Offset(130, 40));
        final doc = RRect.fromRectAndRadius(
            const Rect.fromLTWH(70, 72, 58, 76), const Radius.circular(9));
        canvas.drawRRect(doc, fill);
        canvas.drawRRect(doc, soft);
        for (final (y, w) in [
          (90.0, 30.0),
          (103.0, 38.0),
          (116.0, 24.0),
          (129.0, 14.0)
        ]) {
          canvas.drawLine(Offset(82, y), Offset(82 + w, y), soft);
        }
        canvas.drawCircle(const Offset(124, 140), 18, fill);
        canvas.drawCircle(const Offset(124, 140), 18, soft);
        if (kind == SqArtKind.history) {
          canvas.drawLine(const Offset(124, 132), const Offset(124, 141), soft);
          canvas.drawLine(const Offset(124, 141), const Offset(131, 145), soft);
        } else {
          canvas.drawLine(const Offset(116, 140), const Offset(132, 140), soft);
        }
        burst(const Offset(78, 40));
      case SqArtKind.review:
        bubble(const Offset(136, 36));
        final star = Path();
        const c = Offset(100, 108);
        for (var i = 0; i < 10; i++) {
          final r = i.isEven ? 38.0 : 17.0;
          final a = -1.5708 + i * 3.14159 / 5;
          final p = c + Offset(r * math.cos(a), r * math.sin(a));
          i == 0 ? star.moveTo(p.dx, p.dy) : star.lineTo(p.dx, p.dy);
        }
        star.close();
        canvas.drawPath(star, fill);
        canvas.drawPath(star, soft);
        burst(const Offset(86, 36));
      case SqArtKind.conversation:
        bubble(const Offset(126, 40));
        final big = RRect.fromRectAndRadius(
            const Rect.fromLTWH(56, 70, 84, 56), const Radius.circular(12));
        canvas.drawRRect(big, fill);
        canvas.drawRRect(big, navy);
        canvas.drawPath(
            Path()
              ..moveTo(78, 126)
              ..lineTo(72, 142)
              ..lineTo(96, 126),
            navy);
        canvas.drawLine(const Offset(72, 90), const Offset(122, 90), soft);
        canvas.drawLine(const Offset(72, 105), const Offset(108, 105), soft);
        burst(const Offset(70, 34));
      case SqArtKind.bell:
        final bell = Path()
          ..moveTo(84, 128)
          ..lineTo(146, 128)
          ..quadraticBezierTo(136, 116, 136, 100)
          ..lineTo(136, 88)
          ..quadraticBezierTo(136, 58, 115, 56)
          ..quadraticBezierTo(94, 58, 94, 88)
          ..lineTo(94, 100)
          ..quadraticBezierTo(94, 116, 84, 128)
          ..close();
        canvas.drawPath(bell, fill);
        canvas.drawPath(bell, navy);
        canvas.drawArc(
            Rect.fromCenter(
                center: const Offset(115, 132), width: 20, height: 18),
            0,
            3.14159,
            false,
            navy);
        burst(const Offset(150, 40));
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _EmptyArtPainter oldDelegate) =>
      oldDelegate.kind != kind;
}

/// Outlined rounded button with a leading icon and no arrow ("Take Photo").
class SqPillButtonPlain extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback? onTap;
  const SqPillButtonPlain(
      {super.key, required this.label, required this.icon, this.onTap});
  @override
  Widget build(BuildContext context) => Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: AppColors.border)),
      child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48, minWidth: 136),
              child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  child: Row(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(icon,
                            size: 22,
                            color: onTap == null
                                ? AppColors.textSecondary
                                : AppColors.navy600),
                        const SizedBox(width: 10),
                        Flexible(
                            child: Text(label,
                                style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                    color: onTap == null
                                        ? AppColors.textSecondary
                                        : AppColors.navy900))),
                      ])))));
}

/// Keeps a status badge at its natural width, capped so titles keep room.
class SqBadgeSlot extends StatelessWidget {
  final Widget child;
  const SqBadgeSlot({super.key, required this.child});
  @override
  Widget build(BuildContext context) => ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 140), child: child);
}
