import 'package:flutter/material.dart';
import '../../models/worker_profile.dart';
import '../../services/worker_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/auth_feedback.dart';
import '../../services/auth_service.dart';
import '../../routes/app_routes.dart';

class WorkerPage extends StatelessWidget {
  final String title;
  final Widget child;
  final Widget? footer;
  final int? step;
  final VoidCallback? onBack;
  const WorkerPage(
      {super.key,
      required this.title,
      required this.child,
      this.footer,
      this.step,
      this.onBack});
  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
            child: Center(
                child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 620),
                    child: Column(children: [
                      Padding(
                          padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
                          child: Row(children: [
                            if (onBack != null ||
                                Navigator.of(context).canPop()) ...[
                              AppBackButton(onPressed: onBack),
                              const SizedBox(width: 12)
                            ] else ...[
                              const ServiqoLogoIcon(size: 32),
                              const SizedBox(width: 12)
                            ],
                            Expanded(
                                child: Text(title,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium
                                        ?.copyWith(
                                            fontWeight: FontWeight.w700))),
                            if (step != null)
                              Text('Step $step of 6',
                                  style: Theme.of(context).textTheme.bodySmall),
                          ])),
                      if (step != null)
                        Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            child: StepProgressBar(
                                totalSteps: 6, currentStep: step!)),
                      Expanded(child: child),
                      if (footer != null)
                        Padding(
                            padding: const EdgeInsets.all(20), child: footer!),
                    ])))),
      );
}

class WorkerCard extends StatelessWidget {
  final Widget child;
  const WorkerCard({super.key, required this.child});
  @override
  Widget build(BuildContext context) => Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border)),
      child: child);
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
        color: AppColors.navy50,
        child: Center(
            child: Icon(avatar ? Icons.person_outline : Icons.image_outlined,
                color: AppColors.navy600, size: 32)));
    final image = resolved.isEmpty
        ? fallback
        : Image.network(resolved,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => fallback,
            loadingBuilder: (_, child, progress) => progress == null
                ? child
                : const Center(child: CircularProgressIndicator()));
    return ClipRRect(
        borderRadius: BorderRadius.circular(avatar ? 100 : 12),
        child: SizedBox(width: size, height: size, child: image));
  }
}

class WorkerError extends StatelessWidget {
  final Object error;
  final VoidCallback retry;
  const WorkerError({super.key, required this.error, required this.retry});
  @override
  Widget build(BuildContext context) => Center(
      child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.cloud_off_outlined,
                color: AppColors.textSecondary, size: 42),
            const SizedBox(height: 16),
            Text(error.toString(), textAlign: TextAlign.center),
            const SizedBox(height: 20),
            PrimaryButton(label: 'Try again', onPressed: retry),
            if (error is ApiException &&
                (error as ApiException).status == 401) ...[
              const SizedBox(height: 12),
              SecondaryButton(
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

class WorkerProfileBody extends StatelessWidget {
  final WorkerProfile profile;
  final void Function(int)? edit;
  final VoidCallback? showReviews;
  const WorkerProfileBody(
      {super.key, required this.profile, this.edit, this.showReviews});
  Widget section(BuildContext context, String title, int step, Widget child) =>
      WorkerCard(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(
              child: Text(title,
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700))),
          if (edit != null)
            TextButton(onPressed: () => edit!(step), child: const Text('Edit'))
        ]),
        child,
      ]));
  @override
  Widget build(BuildContext context) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        WorkerCard(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            WorkerImage(
                url: profile.text('profilePicture'), size: 76, avatar: true),
            const SizedBox(width: 16),
            Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  Text(profile.text('name'),
                      style: Theme.of(context)
                          .textTheme
                          .titleLarge
                          ?.copyWith(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 6),
                  Text(
                      profile.text('serviceCategory').isEmpty
                          ? 'Choose a service category'
                          : profile.text('serviceCategory'),
                      style: const TextStyle(color: AppColors.navy600)),
                  const SizedBox(height: 6),
                  Text(profile.text('city').isEmpty
                      ? 'Add your service area'
                      : profile.text('city')),
                ])),
          ]),
          const SizedBox(height: 16),
          Text(profile.text('bio').isEmpty
              ? 'Add a professional bio to introduce your services.'
              : profile.text('bio')),
          const SizedBox(height: 16),
          Row(children: [
            Expanded(
                child: Text('Profile details ${profile.completion}% complete')),
            Text('${profile.completion}%',
                style: const TextStyle(
                    color: AppColors.cyan700, fontWeight: FontWeight.bold))
          ]),
          const SizedBox(height: 8),
          LinearProgressIndicator(
              value: profile.completion / 100,
              color: AppColors.cyan500,
              backgroundColor: AppColors.border),
          if (edit != null)
            Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                    onPressed: () => edit!(1),
                    child: const Text('Edit profile'))),
        ])),
        section(
            context,
            'Service category',
            0,
            Text(profile.text('serviceCategory').isEmpty
                ? 'No category selected'
                : profile.text('serviceCategory'))),
        section(
            context,
            'Skills & specializations',
            2,
            profile.skills.isEmpty
                ? const Text('No skills added yet')
                : Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: profile.skills
                        .map((s) => Chip(
                            label: Text(s), backgroundColor: AppColors.navy50))
                        .toList())),
        section(
            context,
            'Work experience',
            3,
            Row(children: [
              const Icon(Icons.work_outline, color: AppColors.navy600),
              const SizedBox(width: 12),
              Expanded(
                  child: Text(
                      '${profile.number('experience').toStringAsFixed(profile.number('experience') % 1 == 0 ? 0 : 1)} years of experience'))
            ])),
        if (profile.data['hourlyRate'] != null)
          WorkerCard(
              child: Text(
                  'Hourly rate: PKR ${profile.number('hourlyRate').toStringAsFixed(0)}')),
        section(
            context,
            'Portfolio (${profile.portfolio.length})',
            4,
            profile.portfolio.isEmpty
                ? const Text('No work photos added yet')
                : GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: profile.portfolio.length,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 3,
                            crossAxisSpacing: 8,
                            mainAxisSpacing: 8,
                            childAspectRatio: 0.8),
                    itemBuilder: (_, i) {
                      final item = profile.portfolio[i];
                      return Column(children: [
                        Expanded(
                            child: SizedBox(
                                width: double.infinity,
                                child: WorkerImage(
                                    url: item['image']?.toString() ?? ''))),
                        const SizedBox(height: 4),
                        Text(item['title']?.toString() ?? 'Work photo',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 11))
                      ]);
                    })),
        section(
            context,
            'Weekly availability',
            5,
            Column(
                children: profile.availability.entries
                    .map((entry) => Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Row(children: [
                          Expanded(
                              child: Text(
                                  '${entry.key[0].toUpperCase()}${entry.key.substring(1)}')),
                          Text(
                              entry.value.available
                                  ? '${entry.value.from} – ${entry.value.to}'
                                  : 'Unavailable',
                              style: TextStyle(
                                  color: entry.value.available
                                      ? AppColors.cyan700
                                      : AppColors.textSecondary))
                        ])))
                    .toList())),
        WorkerCard(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const Icon(Icons.star, color: Colors.amber),
            const SizedBox(width: 8),
            Expanded(
                child: Text(profile.number('totalReviews') == 0
                    ? 'No ratings yet'
                    : '${profile.number('rating').toStringAsFixed(1)} · ${profile.number('totalReviews').toInt()} reviews')),
            if (showReviews != null)
              TextButton(onPressed: showReviews, child: const Text('View all'))
          ]),
        ])),
      ]);
}
