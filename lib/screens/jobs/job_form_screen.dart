import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../models/service_job.dart';
import '../../routes/app_routes.dart';
import '../../services/job_service.dart';
import '../../services/worker_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/auth_feedback.dart';
import '../../utils/format.dart';
import '../../widgets/serviqo_ui.dart';
import '../../widgets/service_glyphs.dart';
import '../../widgets/mobile_page.dart';
import '../worker/worker_catalog.dart';
import 'job_widgets.dart';

class JobFormScreen extends StatefulWidget {
  final JobService? service;
  final ServiceJob? existing;
  final ImagePicker? picker;
  const JobFormScreen({super.key, this.service, this.existing, this.picker});
  @override
  State<JobFormScreen> createState() => _JobFormScreenState();
}

class _JobFormScreenState extends State<JobFormScreen> {
  late final JobService _service = widget.service ?? JobService();
  final _form = GlobalKey<FormState>();
  final _title = TextEditingController(),
      _description = TextEditingController(),
      _city = TextEditingController(),
      _area = TextEditingController(),
      _budget = TextEditingController(),
      _timing = TextEditingController();
  final _min = TextEditingController(), _max = TextEditingController();
  final List<JobPhoto> _photos = [];
  String _category = '';
  String _timingChoice = 'Flexible timing';
  DateTime? _date;
  TimeOfDay? _time;
  int _step = 0;
  bool _started = false, _busy = false;
  ServiceJob? _existing, _published;
  static const headings = [
    'What do you need help with?',
    'Tell us about your job',
    'Where is the service needed?',
    'Set your budget & time',
    'Add photos of the problem',
    'Review your job'
  ];
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final args = ModalRoute.of(context)?.settings.arguments;
    _existing = widget.existing ?? (args is ServiceJob ? args : null);
    if (_existing != null) {
      final job = _existing!;
      _category = job.text('category');
      _title.text = job.text('title');
      _description.text = job.text('description');
      _city.text = job.city;
      _area.text = job.area;
      _budget.text = job.text('budgetRange');
      _timing.text = job.text('urgency');
      _timingChoice = 'Specific timing';
    } else if (args is String) {
      _category = args;
    }
  }

  @override
  void dispose() {
    for (final c in [
      _title,
      _description,
      _city,
      _area,
      _budget,
      _timing,
      _min,
      _max
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Map<String, String> get _values => {
        'title': _title.text.trim(),
        'description': _description.text.trim(),
        'category': _category,
        'city': _city.text.trim(),
        'area': _area.text.trim(),
        'budgetRange': _budget.text.trim(),
        'urgency': _timingChoice == 'Specific timing'
            ? _timing.text.trim()
            : _timingChoice
      };
  Future<void> _next() async {
    if (_busy || !(_form.currentState?.validate() ?? true)) return;
    FocusManager.instance.primaryFocus?.unfocus();
    if (_step == 0 && _category.isEmpty) {
      authMessage(context, 'Choose one service category.');
      return;
    }
    if (_step == 3 && _existing == null) {
      final min = double.tryParse(_min.text.replaceAll(',', '')),
          max = double.tryParse(_max.text.replaceAll(',', ''));
      if (min == null ||
          max == null ||
          !min.isFinite ||
          !max.isFinite ||
          min < 0 ||
          max < min) {
        authMessage(
            context, 'Enter a valid budget with maximum at least the minimum.');
        return;
      }
      _budget.text =
          'PKR ${min.toStringAsFixed(0)} – ${max.toStringAsFixed(0)}';
    }
    if (_step < 5) {
      setState(() => _step = _existing != null && _step == 3 ? 5 : _step + 1);
      return;
    }
    final error = JobService.validate(_values);
    if (error != null) {
      authMessage(context, error);
      return;
    }
    setState(() => _busy = true);
    try {
      final job =
          await _service.save(_values, id: _existing?.id, photos: _photos);
      if (!mounted) return;
      if (_existing != null) {
        authMessage(context, 'Request updated.');
        Navigator.of(context).pop(true);
      } else {
        setState(() => _published = job);
      }
    } catch (e) {
      if (mounted) authMessage(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _pick(ImageSource source) async {
    if (_photos.length == 5 || _busy) return;
    setState(() => _busy = true);
    try {
      final picker = widget.picker ?? ImagePicker();
      final file = await picker.pickImage(source: source);
      if (file == null) return;
      if (await file.length() > 5 * 1024 * 1024) {
        throw Exception('Choose a photo smaller than 5 MB.');
      }
      final bytes = await file.readAsBytes();
      final error = WorkerService.validateImage(bytes, file.name);
      if (error != null) throw Exception(error);
      if (mounted) setState(() => _photos.add(JobPhoto(bytes, file.name)));
    } catch (e) {
      if (mounted) authMessage(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String? _required(String? value) =>
      value == null || value.trim().isEmpty ? 'This field is required' : null;
  Widget _field(String label, TextEditingController controller,
          {int lines = 1,
          int? maxLength,
          int? minLength,
          TextInputType? keyboard,
          IconData? icon,
          String? hint,
          bool showLabel = true}) =>
      Padding(
          padding: const EdgeInsets.only(bottom: 18),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (showLabel) ...[
              Text(label, style: SqText.label),
              const SizedBox(height: 8),
            ],
            TextFormField(
                controller: controller,
                style: const TextStyle(
                    color: AppColors.navy900, fontSize: 15, height: 1.45),
                maxLines: lines,
                minLines: lines > 1 ? 3 : 1,
                maxLength: maxLength,
                keyboardType: keyboard,
                decoration: InputDecoration(
                    hintText: hint ?? label,
                    counterStyle: SqText.caption,
                    prefixIcon: lines > 1
                        ? null
                        : Icon(icon ?? Icons.description_outlined, size: 22)),
                validator: (value) {
                  final required = _required(value);
                  if (required != null) return required;
                  if (minLength != null && value!.trim().length < minLength) {
                    return 'Enter at least $minLength characters.';
                  }
                  return null;
                }),
          ]));

  Widget _categoryChip() => InkWell(
      onTap: _existing == null ? () => setState(() => _step = 0) : null,
      borderRadius: BorderRadius.circular(16),
      child: Container(
          padding: const EdgeInsets.fromLTRB(12, 10, 16, 10),
          decoration: BoxDecoration(
              color: AppColors.cyan50,
              borderRadius: BorderRadius.circular(16),
              border:
                  Border.all(color: AppColors.cyan500.withValues(alpha: .35))),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            ServiceGlyph(category: _category, size: 26),
            const SizedBox(width: 12),
            Flexible(
                child: Text(_category,
                    style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.navy900))),
            if (_existing == null) ...[
              const SizedBox(width: 12),
              const Icon(Icons.edit_outlined,
                  size: 19, color: AppColors.navy600),
            ],
          ])));

  Widget _categoryGrid() =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        LayoutBuilder(builder: (_, constraints) {
          final columns = constraints.maxWidth >= 300 &&
                  MediaQuery.textScalerOf(context).scale(14) <= 18
              ? 2
              : 1;
          final categories = [
            ...serviceCategories,
            if (_category.isNotEmpty &&
                !serviceCategories.any((c) => c.name == _category))
              ServiceCategory(_category, Icons.home_repair_service, [])
          ];
          return Wrap(
              spacing: 12,
              runSpacing: 12,
              children: categories
                  .map((c) => SizedBox(
                      width:
                          (constraints.maxWidth - 12 * (columns - 1)) / columns,
                      child: SelectionTile(
                          label: c.name,
                          icon: c.icon,
                          glyphCategory: c.name,
                          selected: _category == c.name,
                          onTap: () => setState(() => _category = c.name))))
                  .toList());
        }),
        const SizedBox(height: 20),
        const SqInfoBanner(text: 'Choose one category for this request.'),
      ]);

  Widget _boxed(String label, Widget child) => Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
      decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: SqText.caption),
        const SizedBox(height: 8),
        child,
      ]));

  Widget _pair(Widget a, Widget b) => LayoutBuilder(builder: (context, box) {
        final two = box.maxWidth >= 300 &&
            MediaQuery.textScalerOf(context).scale(14) <= 18;
        if (!two) {
          return Column(children: [a, const SizedBox(height: 12), b]);
        }
        return IntrinsicHeight(
            child:
                Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Expanded(child: a),
          const SizedBox(width: 12),
          Expanded(child: b),
        ]));
      });

  Widget _amount(TextEditingController controller, String hint) =>
      TextFormField(
          controller: controller,
          keyboardType: TextInputType.number,
          style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: AppColors.navy900),
          decoration: InputDecoration(
              isDense: true,
              hintText: hint,
              prefixIcon: const Padding(
                  padding: EdgeInsets.only(left: 10, right: 6),
                  child: Text('PKR',
                      style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary))),
              prefixIconConstraints:
                  const BoxConstraints(minWidth: 0, minHeight: 0),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 12)));

  Widget _pickerBox(
          {required IconData icon,
          required String text,
          required VoidCallback onTap}) =>
      Material(
          color: AppColors.surface,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: const BorderSide(color: AppColors.border)),
          child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: onTap,
              child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
                  child: Row(children: [
                    Icon(icon, size: 20, color: AppColors.navy600),
                    const SizedBox(width: 8),
                    Expanded(
                        child: Text(text,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                                color: AppColors.navy900))),
                    const Icon(Icons.keyboard_arrow_down_rounded,
                        size: 20, color: AppColors.navy600),
                  ]))));

  static const _timingCopy = {
    'As soon as possible': (
      'As soon as possible',
      'I need this service quickly.',
      Icons.bolt_outlined
    ),
    'Specific timing': (
      'Schedule for later',
      "I'll choose a date and time.",
      Icons.calendar_today_outlined
    ),
    'Flexible timing': (
      'Flexible timing',
      "I'm open to suggestions.",
      Icons.schedule_rounded
    ),
  };

  Future<void> _chooseDate() async {
    final now = DateTime.now();
    final date = await showDatePicker(
        context: context,
        initialDate: _date ?? now,
        firstDate: DateTime(now.year, now.month, now.day),
        lastDate: DateTime(now.year + 2));
    if (mounted && date != null) {
      setState(() {
        _date = date;
        _timing.text =
            '${formatDate(date)}${_time == null ? '' : ' · ${_time!.format(context)}'}';
      });
    }
  }

  Future<void> _chooseTime() async {
    final time = await showTimePicker(
        context: context, initialTime: _time ?? TimeOfDay.now());
    if (mounted && time != null) {
      setState(() {
        _time = time;
        _timing.text =
            '${_date == null ? '' : '${formatDate(_date!)} · '}${time.format(context)}';
      });
    }
  }

  Widget _budgetTime() =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Estimated budget', style: SqText.section),
        const SizedBox(height: 12),
        if (_existing == null)
          _pair(_boxed('Minimum', _amount(_min, '3,000')),
              _boxed('Maximum', _amount(_max, '5,000')))
        else
          _field('Budget range', _budget,
              maxLength: 150,
              showLabel: false,
              icon: Icons.account_balance_wallet_outlined),
        const SizedBox(height: 12),
        Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
                color: AppColors.navy50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border)),
            child: const Row(children: [
              Icon(Icons.info_outline_rounded,
                  size: 20, color: AppColors.navy600),
              SizedBox(width: 10),
              Expanded(
                  child: Text(
                      'Workers can submit proposals based on your job details.',
                      style: SqText.caption)),
            ])),
        const SizedBox(height: 24),
        const Text('When do you need it?', style: SqText.section),
        const SizedBox(height: 12),
        for (final entry in _timingCopy.entries)
          Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: SqSelectCard(
                  title: entry.value.$1,
                  subtitle: entry.value.$2,
                  icon: entry.value.$3,
                  selected: _timingChoice == entry.key,
                  onTap: () => setState(() => _timingChoice = entry.key))),
        if (_timingChoice == 'Specific timing') ...[
          const SizedBox(height: 12),
          const Text('Preferred time', style: SqText.section),
          const SizedBox(height: 12),
          _pair(
              _boxed(
                  'Preferred Date',
                  _pickerBox(
                      icon: Icons.calendar_today_outlined,
                      text: _date == null ? 'Choose date' : formatDate(_date!),
                      onTap: _chooseDate)),
              _boxed(
                  'Preferred Time',
                  _pickerBox(
                      icon: Icons.schedule_rounded,
                      text: _time == null
                          ? 'Choose time'
                          : _time!.format(context),
                      onTap: _chooseTime))),
          const SizedBox(height: 16),
          _field('Preferred date and time / timing instructions', _timing,
              maxLength: 250,
              hint: 'e.g. 16 Oct 2026 · 10 AM – 12 PM',
              icon: Icons.edit_calendar_outlined),
        ],
        const SizedBox(height: 4),
        const SqInfoBanner(
            icon: Icons.shield_outlined,
            text:
                'You can discuss the final price and timing with your worker. This does not reserve a worker or confirm an appointment.'),
      ]);

  Widget _photoGrid({bool removable = true}) =>
      LayoutBuilder(builder: (context, box) {
        final tile = (box.maxWidth - 20) / 3;
        return Wrap(spacing: 10, runSpacing: 10, children: [
          for (final entry in _photos.asMap().entries)
            SizedBox(
                width: tile,
                height: tile,
                child: Stack(fit: StackFit.expand, children: [
                  ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.memory(entry.value.bytes,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => const ColoredBox(
                              color: AppColors.navy50,
                              child: Icon(Icons.broken_image_outlined)))),
                  if (removable)
                    Positioned(
                        top: 6,
                        right: 6,
                        child: Material(
                            color: Colors.white,
                            shape: const CircleBorder(),
                            elevation: 1,
                            child: InkWell(
                                customBorder: const CircleBorder(),
                                onTap: () =>
                                    setState(() => _photos.removeAt(entry.key)),
                                child: const Tooltip(
                                    message: 'Remove photo',
                                    child: Padding(
                                        padding: EdgeInsets.all(5),
                                        child: Icon(Icons.close_rounded,
                                            size: 16,
                                            color: AppColors.navy900)))))),
                ])),
          if (removable && _photos.length < 5)
            SizedBox(
                width: tile,
                height: tile,
                child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => _pick(ImageSource.gallery),
                    child: DashedPanel(
                        color: AppColors.surface,
                        borderColor: const Color(0xFFC5CBE6),
                        padding: EdgeInsets.zero,
                        child: SizedBox(
                            height: tile,
                            child: const FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      SqIconBox(
                                          icon: Icons.add_rounded,
                                          size: 38,
                                          circle: true),
                                      SizedBox(height: 6),
                                      Text('Add more',
                                          style: TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w600,
                                              color: AppColors.navy500)),
                                    ])))))),
        ]);
      });

  Widget _photoStep() =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        DashedPanel(
            child: Column(children: [
          const SqIconBox(
              icon: Icons.photo_camera_outlined, size: 72, teal: true),
          const SizedBox(height: 14),
          const Text('Add job photos', style: SqText.section),
          const SizedBox(height: 4),
          const Text('Take a photo or choose from your gallery.',
              textAlign: TextAlign.center, style: SqText.meta),
          const SizedBox(height: 16),
          Wrap(
              spacing: 10,
              runSpacing: 10,
              alignment: WrapAlignment.center,
              children: [
                SqPillButtonPlain(
                    label: 'Take Photo',
                    icon: Icons.photo_camera_outlined,
                    onTap: _photos.length >= 5
                        ? null
                        : () => _pick(ImageSource.camera)),
                SqPillButtonPlain(
                    label: 'Gallery',
                    icon: Icons.image_outlined,
                    onTap: _photos.length >= 5
                        ? null
                        : () => _pick(ImageSource.gallery)),
              ]),
        ])),
        const SizedBox(height: 22),
        Text.rich(
            TextSpan(text: 'Attached photos', children: [
              TextSpan(
                  text: ' (${_photos.length}/5)',
                  style: const TextStyle(color: AppColors.textSecondary)),
            ]),
            style: SqText.label.copyWith(fontSize: 16),
            semanticsLabel: 'Attached photos (${_photos.length}/5)'),
        const SizedBox(height: 12),
        if (_photos.isNotEmpty) ...[_photoGrid(), const SizedBox(height: 16)],
        const SqInfoBanner(
            text:
                'Upload up to 5 photos, 5 MB each. Clear images help workers prepare accurate proposals.'),
        if (_photos.isEmpty)
          Center(
              child: TextButton(
                  onPressed: _next, child: const Text('Skip for now'))),
      ]);

  Widget _reviewRow(IconData icon, String text, {bool last = false}) =>
      Container(
          padding: const EdgeInsets.symmetric(vertical: 13),
          decoration: BoxDecoration(
              border: last
                  ? null
                  : const Border(bottom: BorderSide(color: AppColors.border))),
          child: Row(children: [
            Icon(icon, size: 22, color: AppColors.navy600),
            const SizedBox(width: 16),
            Expanded(
                child: Text(text,
                    style: const TextStyle(
                        fontSize: 15, height: 1.35, color: AppColors.navy900))),
          ]));

  Widget _review() =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SqCard(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 6),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                ServiceGlyphBox(category: _category, size: 60),
                const SizedBox(width: 12),
                Flexible(
                    child: SqStatusBadge(label: _category, tone: SqTone.teal)),
              ]),
              const SizedBox(height: 14),
              Text(_title.text,
                  style: const TextStyle(
                      fontSize: 21,
                      height: 1.25,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.3,
                      color: AppColors.navy900)),
              const SizedBox(height: 8),
              Text(_description.text, style: SqText.body),
              const SizedBox(height: 8),
              const Divider(height: 1),
              _reviewRow(
                  Icons.location_on_outlined, '${_area.text}, ${_city.text}'),
              _reviewRow(Icons.account_balance_wallet_outlined, _budget.text),
              _reviewRow(Icons.calendar_today_outlined, _values['urgency']!,
                  last: true),
            ])),
        if (_photos.isNotEmpty ||
            (_existing != null && _existing!.images.isNotEmpty))
          SqCard(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Row(children: [
                  const Expanded(
                      child: Text('Attached Photos', style: SqText.cardTitle)),
                  if (_existing == null)
                    SqTextAction(
                        label: 'Edit', onTap: () => setState(() => _step = 4)),
                ]),
                const SizedBox(height: 8),
                if (_existing != null)
                  JobGallery(images: _existing!.images)
                else
                  _photoGrid(removable: false),
              ])),
        SqCard(
            onTap: () => setState(() => _step = 1),
            child: const Row(children: [
              Icon(Icons.edit_outlined, size: 22, color: AppColors.navy600),
              SizedBox(width: 16),
              Expanded(
                  child: Text('Edit Job Details',
                      style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.navy600))),
              Icon(Icons.chevron_right_rounded, color: AppColors.navy600),
            ])),
        const SqInfoBanner(
            icon: Icons.check_circle_outline_rounded,
            text: 'Your job will be visible to relevant service providers.'),
      ]);

  void _back() {
    if (_step > 0) {
      setState(() => _step = _existing != null && _step == 5 ? 3 : _step - 1);
    } else {
      Navigator.of(context).maybePop();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_published != null) {
      return MobilePage(
          title: 'Request posted',
          showBack: false,
          footer: Column(mainAxisSize: MainAxisSize.min, children: [
            SqPrimaryButton(
                label: 'View My Job',
                onPressed: () => Navigator.of(context).pushReplacementNamed(
                    AppRoutes.jobDetail,
                    arguments: _published!.id)),
            const SizedBox(height: 12),
            SqSecondaryButton(
                label: 'Back to Home',
                onPressed: () => Navigator.of(context)
                    .pushNamedAndRemoveUntil(AppRoutes.home, (_) => false)),
          ]),
          child: PageBody(children: [
            const Center(child: SqSuccessHero()),
            const SizedBox(height: 18),
            const Text('Your job is live!',
                textAlign: TextAlign.center, style: SqText.pageTitle),
            const SizedBox(height: 10),
            const Text('Your service request has been posted successfully.',
                textAlign: TextAlign.center, style: SqText.subtitle),
            const SizedBox(height: 24),
            JobCompactCard(job: _published!),
            const SqInfoBanner(
                circled: true,
                icon: Icons.notifications_none_rounded,
                text:
                    'Workers can now view your request. Proposals will appear on your job details.'),
          ]));
    }
    final section = switch (_step) {
      0 => _categoryGrid(),
      1 => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _categoryChip(),
          const SizedBox(height: 20),
          _field('Job Title', _title,
              maxLength: 120, minLength: 5, icon: Icons.description_outlined),
          _field('Describe the problem', _description,
              lines: 5, maxLength: 5000, minLength: 20),
          const SqInfoBanner(
              text: 'Clear descriptions help workers send accurate proposals.'),
        ]),
      2 => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Service location', style: SqText.section),
          const SizedBox(height: 14),
          _field('City', _city,
              maxLength: 100, icon: Icons.location_on_outlined),
          _field('Area / service address', _area,
              maxLength: 150,
              icon: Icons.apartment_outlined,
              hint: 'Area / service address'),
          const SqInfoBanner(
              icon: Icons.shield_outlined,
              text:
                  'Location details are included in the job listing. A map pin is not supported for this request.'),
        ]),
      3 => _budgetTime(),
      4 => _photoStep(),
      _ => _review(),
    };
    return PopScope(
        canPop: !_busy && _step == 0,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop && !_busy) _back();
        },
        child: MobilePage(
          title: _existing == null ? 'Post a Job' : 'Edit Job',
          badge: _existing == null ? 'Post a job' : 'Edit job',
          badgeIcon: Icons.assignment_outlined,
          step: switch (_step) { 0 => 1, 1 || 2 => 2, 3 || 4 => 3, _ => 4 },
          steps: 4,
          onBack: _busy ? () {} : _back,
          footer: SqPrimaryButton(
              label: _step == 5
                  ? (_existing == null ? 'Publish Job' : 'Save Changes')
                  : 'Continue',
              loading: _busy,
              onPressed: _next,
              teal: _step == 5),
          child: AbsorbPointer(
              absorbing: _busy,
              child: SingleChildScrollView(
                  key: ValueKey(_step),
                  padding:
                      const EdgeInsets.fromLTRB(Sq.gutter, 22, Sq.gutter, 20),
                  child: Form(
                      key: _form,
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SqPageHeading(
                                title: headings[_step],
                                subtitle: const [
                                  'Choose the service that best matches your job.',
                                  'A few details will help professionals understand your needs.',
                                  'Add the location where the professional should arrive.',
                                  'Choose what works best for your service request.',
                                  'Photos help professionals understand what needs fixing.',
                                  'Make sure everything looks right before posting.',
                                ][_step]),
                            const SizedBox(height: 22),
                            section
                          ])))),
        ));
  }
}
