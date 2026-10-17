import 'package:flutter/material.dart';
import '../../models/worker_profile.dart';
import '../../services/worker_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/auth_feedback.dart';
import '../../services/auth_service.dart';
import '../../routes/app_routes.dart';
import '../../widgets/mobile_page.dart';
import '../../widgets/serviqo_ui.dart';
import '../../widgets/service_glyphs.dart';
import 'worker_catalog.dart';

class WorkerPage extends StatelessWidget {
  final String title;
  final Widget child;
  final Widget? footer;
  final int? step;
  final int steps;
  final VoidCallback? onBack;
  final String? badge;
  final IconData? badgeIcon;
  final bool centerTitle;
  final Widget? trailing;
  final Widget? bottomNav;
  const WorkerPage(
      {super.key,
      required this.title,
      required this.child,
      this.footer,
      this.step,
      this.steps = 6,
      this.onBack,
      this.badge,
      this.badgeIcon,
      this.centerTitle = false,
      this.trailing,
      this.bottomNav});
  @override
  Widget build(BuildContext context) => MobilePage(
      title: title,
      step: step,
      steps: steps,
      onBack: onBack,
      footer: footer,
      badge: badge,
      badgeIcon: badgeIcon,
      centerTitle: centerTitle,
      trailing: trailing,
      bottomNav: bottomNav,
      child: child);
}

class WorkerCard extends StatelessWidget {
  final Widget child;
  const WorkerCard({super.key, required this.child});
  @override
  Widget build(BuildContext context) => SqCard(child: child);
}

class WorkerImage extends StatelessWidget {
  final String url;
  final double? size;
  final bool avatar;
  const WorkerImage(
      {super.key, required this.url, this.size, this.avatar = false});
  @override
  Widget build(BuildContext context) {
    final resolved = WorkerService.imageUrl(url);
    final fallback = Container(
        color: avatar ? const Color(0xFFE3E7F8) : AppColors.navy50,
        child: Center(
            child: Icon(
                avatar ? Icons.person_outline_rounded : Icons.image_outlined,
                color: AppColors.navy600,
                size: (size ?? 64) * (avatar ? .42 : .3))));
    final image = resolved.isEmpty
        ? fallback
        : Image.network(resolved,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => fallback,
            loadingBuilder: (_, child, progress) => progress == null
                ? child
                : const Center(
                    child: CircularProgressIndicator(strokeWidth: 2)));
    return ClipRRect(
        borderRadius: BorderRadius.circular(avatar ? 200 : 12),
        child: SizedBox(width: size, height: size, child: image));
  }
}

class WorkerError extends StatelessWidget {
  final Object error;
  final VoidCallback retry;
  const WorkerError({super.key, required this.error, required this.retry});
  @override
  Widget build(BuildContext context) => Center(
      child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const SqIconBox(icon: Icons.cloud_off_outlined, size: 64),
            const SizedBox(height: 16),
            Text(error.toString(),
                textAlign: TextAlign.center, style: SqText.body),
            const SizedBox(height: 20),
            SqPrimaryButton(label: 'Try again', onPressed: retry),
            if (error is ApiException &&
                (error as ApiException).status == 401) ...[
              const SizedBox(height: 12),
              SqSecondaryButton(
                  label: 'Sign in again',
                  onPressed: () async {
                    final cleared = await authTask(context, () async {
                      await AuthService.instance.clearSession();
                      return true;
                    });
                    if (context.mounted && cleared == true) {
                      Navigator.of(context).pushNamedAndRemoveUntil(
                          AppRoutes.login, (_) => false);
                    }
                  }),
            ],
          ])));
}

/// Formats a stored `HH:mm` value as `9:00 AM`.
String formatClock(String value) {
  final parts = value.split(':');
  final hour = int.tryParse(parts.first);
  final minute = parts.length > 1 ? int.tryParse(parts[1]) : 0;
  if (hour == null || minute == null) return value;
  final suffix = hour < 12 ? 'AM' : 'PM';
  final h12 = hour % 12 == 0 ? 12 : hour % 12;
  return '$h12:${minute.toString().padLeft(2, '0')} $suffix';
}

const _shortDays = {
  'monday': 'Mon',
  'tuesday': 'Tue',
  'wednesday': 'Wed',
  'thursday': 'Thu',
  'friday': 'Fri',
  'saturday': 'Sat',
  'sunday': 'Sun'
};

/// "Mon–Fri", "Mon, Wed, Sat" — contiguous runs collapse to ranges.
String dayRange(List<String> days) {
  final idx = days.map(weekDays.indexOf).where((i) => i >= 0).toList()..sort();
  final runs = <List<int>>[];
  for (final i in idx) {
    if (runs.isNotEmpty && runs.last.last == i - 1) {
      runs.last.add(i);
    } else {
      runs.add([i]);
    }
  }
  return runs
      .map((run) => run.length >= 3
          ? '${_shortDays[weekDays[run.first]]}–${_shortDays[weekDays[run.last]]}'
          : run.map((i) => _shortDays[weekDays[i]]).join(', '))
      .join(', ');
}

/// Headline and detail lines for a weekly schedule.
(String, String) availabilitySummary(Map<String, DaySchedule> schedule) {
  final open = weekDays.where((d) => schedule[d]?.available == true).toList();
  if (open.isEmpty) return ('No working days set', 'Add your working hours.');
  final groups = <String, List<String>>{};
  for (final day in open) {
    final s = schedule[day]!;
    groups
        .putIfAbsent('${formatClock(s.from)} – ${formatClock(s.to)}', () => [])
        .add(day);
  }
  final detail = groups.entries
      .map(
          (e) => groups.length == 1 ? e.key : '${e.key} (${dayRange(e.value)})')
      .join('  •  ');
  return ('Available ${dayRange(open)}', detail);
}

class WorkerProfileBody extends StatelessWidget {
  final WorkerProfile profile;
  final void Function(int)? edit;
  final VoidCallback? showReviews;
  const WorkerProfileBody(
      {super.key, required this.profile, this.edit, this.showReviews});

  Widget _editLink(int step) => edit == null
      ? const SizedBox()
      : SqTextAction(label: 'Edit', onTap: () => edit!(step));

  Widget _header(BuildContext context) {
    final category = profile.text('serviceCategory');
    final ring = SizedBox(
        width: 84,
        height: 84,
        child: Stack(fit: StackFit.expand, children: [
          CircularProgressIndicator(
              value: profile.completion / 100,
              strokeWidth: 7,
              strokeCap: StrokeCap.round,
              color: AppColors.cyan500,
              backgroundColor: const Color(0xFFDDF8F3)),
          Center(
              child: FittedBox(
                  child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        Text('${profile.completion}%',
                            style: const TextStyle(
                                color: AppColors.cyan700,
                                fontSize: 20,
                                fontWeight: FontWeight.w800)),
                        const Text('Complete',
                            style: TextStyle(
                                color: AppColors.cyan700, fontSize: 11)),
                      ])))),
        ]));
    final avatar = Stack(clipBehavior: Clip.none, children: [
      Container(
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white,
              border: Border.all(color: AppColors.border)),
          child: WorkerImage(
              url: profile.text('profilePicture'), size: 92, avatar: true)),
      if (edit != null)
        Positioned(
            right: -2,
            bottom: 2,
            child: Material(
                color: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                    side: const BorderSide(color: AppColors.border)),
                child: InkWell(
                    onTap: () => edit!(1),
                    borderRadius: BorderRadius.circular(10),
                    child: const Padding(
                        padding: EdgeInsets.all(7),
                        child: Icon(Icons.photo_camera_outlined,
                            size: 18, color: AppColors.navy900))))),
    ]);
    final info =
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(profile.text('name').isEmpty ? 'Your name' : profile.text('name'),
          style: const TextStyle(
              fontSize: 23,
              height: 1.2,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.4,
              color: AppColors.navy900)),
      const SizedBox(height: 8),
      InkWell(
          onTap: edit == null ? null : () => edit!(0),
          borderRadius: BorderRadius.circular(20),
          child: Container(
              padding: const EdgeInsets.fromLTRB(10, 6, 14, 6),
              decoration: BoxDecoration(
                  color: AppColors.cyan50,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                      color: AppColors.cyan500.withValues(alpha: .35))),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                ServiceGlyph(category: category, size: 18),
                const SizedBox(width: 8),
                Flexible(
                    child: Text(
                        category.isEmpty ? 'Choose a category' : category,
                        style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: AppColors.navy900))),
              ]))),
      const SizedBox(height: 8),
      SqMetaLine(
          icon: Icons.location_on_outlined,
          gap: 0,
          text: profile.text('city').isEmpty
              ? 'Add your service area'
              : profile.text('city')),
    ]);
    return LayoutBuilder(builder: (context, box) {
      final roomy = box.maxWidth >= 340 &&
          MediaQuery.textScalerOf(context).scale(14) <= 17;
      if (roomy) {
        return Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
          avatar,
          const SizedBox(width: 16),
          Expanded(child: info),
          const SizedBox(width: 8),
          ring,
        ]);
      }
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [avatar, const Spacer(), ring]),
        const SizedBox(height: 14),
        info,
      ]);
    });
  }

  Widget _stats(BuildContext context) {
    final years = profile.number('experience');
    final stats = [
      (
        Icons.work_outline_rounded,
        years.toStringAsFixed(years % 1 == 0 ? 0 : 1),
        'Years Experience'
      ),
      (Icons.layers_outlined, '${profile.skills.length}', 'Skills'),
      (
        Icons.image_outlined,
        '${profile.portfolio.length}',
        'Portfolio Projects'
      ),
    ];
    Widget item((IconData, String, String) s, {bool stacked = true}) {
      final text = Column(
          crossAxisAlignment:
              stacked ? CrossAxisAlignment.center : CrossAxisAlignment.start,
          children: [
            Text(s.$2,
                style: const TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    color: AppColors.navy900)),
            Text(s.$3,
                textAlign: stacked ? TextAlign.center : TextAlign.start,
                style: SqText.caption),
          ]);
      if (stacked) {
        return Column(children: [
          SqIconBox(icon: s.$1, size: 40, circle: true),
          const SizedBox(height: 8),
          text,
        ]);
      }
      return Row(children: [
        SqIconBox(icon: s.$1, size: 40, circle: true),
        const SizedBox(width: 12),
        Expanded(child: text),
      ]);
    }

    return SqCard(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        child: LayoutBuilder(builder: (context, box) {
          final row = box.maxWidth >= 320 &&
              MediaQuery.textScalerOf(context).scale(14) <= 16;
          if (!row) {
            return Column(
                children: stats
                    .map((s) => Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: item(s, stacked: false)))
                    .toList());
          }
          return IntrinsicHeight(
              child: Row(children: [
            for (var i = 0; i < stats.length; i++) ...[
              if (i > 0)
                const VerticalDivider(
                    width: 16, thickness: 1, color: AppColors.border),
              Expanded(child: item(stats[i])),
            ]
          ]));
        }));
  }

  @override
  Widget build(BuildContext context) {
    final (headline, hours) = availabilitySummary(profile.availability);
    final hourly = profile.data['hourlyRate'];
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _header(context),
      const SizedBox(height: 16),
      Text(
          profile.text('bio').isEmpty
              ? 'Add a professional bio to introduce your services.'
              : profile.text('bio'),
          style: SqText.body),
      if (hourly != null) ...[
        const SizedBox(height: 8),
        Text(
            'Hourly rate: PKR ${profile.number('hourlyRate').toStringAsFixed(0)}',
            style: SqText.value),
      ],
      const SizedBox(height: 16),
      _stats(context),
      SqCard(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Expanded(child: Text('Skills', style: SqText.section)),
          _editLink(2),
        ]),
        const SizedBox(height: 8),
        if (profile.skills.isEmpty)
          const Text('No skills added yet', style: SqText.meta)
        else
          Wrap(
              spacing: 8,
              runSpacing: 8,
              children: profile.skills
                  .map((s) => Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 9),
                      decoration: BoxDecoration(
                          color: AppColors.navy50,
                          borderRadius: BorderRadius.circular(24)),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        Icon(skillIcon(s), size: 18, color: AppColors.navy600),
                        const SizedBox(width: 8),
                        Flexible(
                            child: Text(s,
                                style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w500,
                                    color: AppColors.navy900))),
                      ])))
                  .toList()),
      ])),
      SqCard(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Expanded(child: Text('Recent Work', style: SqText.section)),
          if (edit != null)
            SqArrowLink(
                label: 'View all',
                color: AppColors.cyan700,
                onTap: () => edit!(4)),
        ]),
        const SizedBox(height: 10),
        if (profile.portfolio.isEmpty)
          const Text('No work photos added yet', style: SqText.meta)
        else
          LayoutBuilder(builder: (context, box) {
            final tile = (box.maxWidth - 16) / 3;
            return Wrap(
                spacing: 8,
                runSpacing: 8,
                children: profile.portfolio
                    .take(edit == null ? profile.portfolio.length : 3)
                    .map((item) => Tooltip(
                        message: item['title']?.toString() ?? 'Work photo',
                        child: SizedBox(
                            width: tile,
                            height: tile,
                            child: WorkerImage(
                                url: item['image']?.toString() ?? ''))))
                    .toList());
          }),
      ])),
      Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.fromLTRB(14, 14, 8, 14),
          decoration: BoxDecoration(
              color: AppColors.cyan50,
              borderRadius: BorderRadius.circular(Sq.radius),
              border:
                  Border.all(color: AppColors.cyan500.withValues(alpha: .4))),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const SqIconBox(
                icon: Icons.schedule_rounded,
                size: 44,
                teal: true,
                circle: true),
            const SizedBox(width: 14),
            Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  Text(headline, style: SqText.cardTitle),
                  const SizedBox(height: 4),
                  Text(hours, style: SqText.caption),
                ])),
            _editLink(5),
          ])),
      SqCard(
          onTap: showReviews,
          child: Row(children: [
            const SqIconBox(icon: Icons.star_border_rounded, size: 44),
            const SizedBox(width: 14),
            Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  const Text('Ratings & Reviews', style: SqText.cardTitle),
                  const SizedBox(height: 2),
                  Text(
                      profile.number('totalReviews') == 0
                          ? 'No ratings yet'
                          : '${profile.number('rating').toStringAsFixed(1)} · ${profile.number('totalReviews').toInt()} reviews',
                      style: SqText.caption),
                ])),
            if (showReviews != null)
              const Icon(Icons.chevron_right_rounded, color: AppColors.navy900),
          ])),
    ]);
  }
}
