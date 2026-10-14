import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../models/worker_profile.dart';
import '../../routes/app_routes.dart';
import '../../services/auth_service.dart';
import '../../services/worker_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/auth_feedback.dart';
import '../../widgets/common_widgets.dart';
import 'worker_catalog.dart';
import 'worker_widgets.dart';

class WorkerSetupScreen extends StatefulWidget {
  final WorkerService? service;
  final int initialStep;
  final bool editing;
  final ImagePicker? imagePicker;
  const WorkerSetupScreen(
      {super.key,
      this.service,
      this.initialStep = 0,
      this.editing = false,
      this.imagePicker});
  @override
  State<WorkerSetupScreen> createState() => _WorkerSetupScreenState();
}

class _WorkerSetupScreenState extends State<WorkerSetupScreen> {
  late final WorkerService _service = widget.service ?? WorkerService();
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _city = TextEditingController();
  final _address = TextEditingController();
  final _bio = TextEditingController();
  final _years = TextEditingController();
  final _rate = TextEditingController();
  final _customCategory = TextEditingController();
  WorkerProfile? _profile;
  Object? _error;
  int _step = 0;
  bool _editing = false;
  bool _started = false;
  bool _busy = false;
  String _category = '';
  final Set<String> _skills = {};
  List<Map<String, dynamic>> _portfolio = [];
  Map<String, DaySchedule> _schedule = {};
  Uint8List? _photo;
  String? _photoName;
  static const _titles = [
    'Select Your Service Category',
    'Basic Information',
    'Skills & Specializations',
    'Work Experience',
    'Portfolio',
    'Availability',
    'Profile Preview'
  ];
  static const _subtitles = [
    'Choose the category that best matches your skills and expertise.',
    'Add your basic details to create your profile.',
    'Select the skills and services you offer.',
    'Tell customers how many years you have worked.',
    'Upload photos of previous work to showcase your skills and quality.',
    'Set your working days and hours.',
    'Review your saved details before finishing setup.'
  ];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      final args = ModalRoute.of(context)?.settings.arguments;
      _step = args is Map && args['step'] is int
          ? (args['step'] as int).clamp(0, 5)
          : widget.initialStep.clamp(0, 5);
      _editing = args is Map ? args['editing'] == true : widget.editing;
      _load();
    }
  }

  Future<void> _load() async {
    setState(() {
      _error = null;
      _profile = null;
    });
    try {
      final profile = await _service.profile();
      if (!mounted) return;
      _name.text = profile.text('name');
      _email.text = profile.text('email');
      _city.text = profile.text('city');
      _address.text = profile.text('address');
      _bio.text = profile.text('bio');
      _years.text = profile
          .number('experience')
          .toStringAsFixed(profile.number('experience') % 1 == 0 ? 0 : 1);
      _rate.text =
          profile.data['hourlyRate'] == null ? '' : profile.text('hourlyRate');
      _category = profile.text('serviceCategory');
      _skills.clear();
      _skills.addAll(profile.skills);
      _portfolio = profile.portfolio;
      _schedule = profile.availability;
      setState(() => _profile = profile);
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  @override
  void dispose() {
    for (final controller in [
      _name,
      _email,
      _city,
      _address,
      _bio,
      _years,
      _rate,
      _customCategory
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  String get _categoryValue =>
      _category == 'Other' && _customCategory.text.trim().isNotEmpty
          ? _customCategory.text.trim()
          : _category;
  Future<void> _save() async {
    if (_busy || !(_form.currentState?.validate() ?? true)) return;
    FocusManager.instance.primaryFocus?.unfocus();
    if (_step == 6) {
      Navigator.of(context)
          .pushNamedAndRemoveUntil(AppRoutes.home, (_) => false);
      return;
    }
    setState(() => _busy = true);
    try {
      switch (_step) {
        case 0:
          if (_category.isEmpty) {
            throw ApiException('Choose a service category.');
          }
          await _service.updateProfile({'serviceCategory': _categoryValue});
          break;
        case 1:
          await _service.updateProfile({
            'name': _name.text.trim(),
            if (_email.text.trim().isNotEmpty)
              'email': _email.text.trim().toLowerCase(),
            'city': _city.text.trim(),
            'address': _address.text.trim(),
            'bio': _bio.text.trim()
          }, image: _photo, filename: _photoName);
          _photo = null;
          _photoName = null;
          break;
        case 2:
          if (_skills.isEmpty && !_editing) {
            throw ApiException('Select at least one skill.');
          }
          await _service.updateSkills(_skills.toList(), _categoryValue,
              _rate.text.trim().isEmpty ? null : double.parse(_rate.text));
          break;
        case 3:
          await _service
              .updateProfile({'experience': double.parse(_years.text)});
          break;
        case 4:
          break; // Portfolio uploads/deletions are individually persisted.
        case 5:
          await _service.updateAvailability(_schedule);
          break;
      }
      if (!mounted) return;
      if (_editing) {
        authMessage(context, 'Changes saved.');
        Navigator.of(context).pop(true);
        return;
      }
      // Refresh the preview from the server; do not present unsaved form values.
      final saved = await _service.profile();
      if (mounted) {
        setState(() {
          _profile = saved;
          _step++;
        });
      }
    } catch (e) {
      if (mounted) authMessage(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<({Uint8List bytes, String name})?> _pick() async {
    try {
      final file = await (widget.imagePicker ?? ImagePicker())
          .pickImage(source: ImageSource.gallery);
      if (file == null) return null;
      if (await file.length() > 5 * 1024 * 1024) {
        throw ApiException('Choose an image smaller than 5 MB.');
      }
      final bytes = await file.readAsBytes();
      final error = WorkerService.validateImage(bytes, file.name);
      if (error != null) throw ApiException(error);
      return (bytes: bytes, name: file.name);
    } catch (e) {
      if (mounted) authMessage(context, e);
      return null;
    }
  }

  Future<void> _pickPhoto() async {
    final image = await _pick();
    if (mounted && image != null) {
      setState(() {
        _photo = image.bytes;
        _photoName = image.name;
      });
    }
  }

  Future<String?> _askText(String title, {String label = 'Title'}) =>
      showDialog<String>(
          context: context,
          builder: (_) => _WorkerTextDialog(title: title, label: label));

  Future<void> _uploadWork() async {
    if (_busy) return;
    final image = await _pick();
    if (!mounted || image == null) return;
    final caption =
        await _askText('Describe this work photo', label: 'Caption');
    if (!mounted || caption == null) return;
    setState(() => _busy = true);
    try {
      final item =
          await _service.addPortfolio(image.bytes, image.name, caption);
      if (mounted) {
        setState(() => _portfolio.add(item));
        authMessage(context, 'Work photo uploaded.');
      }
    } catch (e) {
      if (mounted) authMessage(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _removeWork(Map<String, dynamic> item) async {
    final remove = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
                title: const Text('Remove work photo?'),
                content: Text(item['title']?.toString() ??
                    'This photo will be removed from your portfolio.'),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.of(context).pop(false),
                      child: const Text('Cancel')),
                  TextButton(
                      onPressed: () => Navigator.of(context).pop(true),
                      child: const Text('Remove'))
                ]));
    if (!mounted || remove != true) return;
    setState(() => _busy = true);
    try {
      final portfolio = await _service.removePortfolio(item['_id'].toString());
      if (mounted) setState(() => _portfolio = portfolio);
    } catch (e) {
      if (mounted) authMessage(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _chooseTime(String day, bool start) async {
    final schedule = _schedule[day]!;
    final pieces = (start ? schedule.from : schedule.to).split(':');
    final selected = await showTimePicker(
        context: context,
        initialTime: TimeOfDay(
            hour: (int.tryParse(pieces.first) ?? 9).clamp(0, 23),
            minute: pieces.length > 1
                ? (int.tryParse(pieces[1]) ?? 0).clamp(0, 59)
                : 0));
    if (mounted && selected != null) {
      setState(() {
        final value =
            '${selected.hour.toString().padLeft(2, '0')}:${selected.minute.toString().padLeft(2, '0')}';
        if (start) {
          schedule.from = value;
        } else {
          schedule.to = value;
        }
      });
    }
  }

  String? _required(String? value) =>
      value == null || value.trim().isEmpty ? 'This field is required' : null;
  String? _nonNegative(String? value, {bool optional = false}) {
    if (optional && (value == null || value.trim().isEmpty)) return null;
    final number = double.tryParse(value?.trim() ?? '');
    return number == null || !number.isFinite || number < 0
        ? 'Enter a non-negative number'
        : null;
  }

  Widget _field(String label, TextEditingController controller,
          {String? Function(String?)? validator,
          TextInputType? keyboard,
          bool readOnly = false}) =>
      Padding(
          padding: const EdgeInsets.only(bottom: 20),
          child: AppTextField(
              label: label,
              hintText: label,
              controller: controller,
              validator: validator,
              keyboardType: keyboard,
              readOnly: readOnly));
  Widget _categories() {
    final choices = [
      ...serviceCategories,
      if (_category.isNotEmpty &&
          !serviceCategories.any((c) => c.name == _category))
        ServiceCategory(_category, Icons.home_repair_service, [])
    ];
    return Column(children: [
      GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: choices.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: 0.92),
          itemBuilder: (_, i) {
            final category = choices[i];
            final selected = _category == category.name;
            return Semantics(
                selected: selected,
                button: true,
                child: InkWell(
                    onTap: () => setState(() => _category = category.name),
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                        decoration: BoxDecoration(
                            color:
                                selected ? AppColors.cyan50 : AppColors.surface,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                                color: selected
                                    ? AppColors.cyan700
                                    : AppColors.border,
                                width: selected ? 2 : 1)),
                        child: Stack(children: [
                          Center(
                              child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                Icon(category.icon,
                                    color: AppColors.navy600, size: 34),
                                const SizedBox(height: 10),
                                Text(category.name,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600))
                              ])),
                          if (selected)
                            const Positioned(
                                top: 7,
                                right: 7,
                                child: Icon(Icons.check_circle,
                                    size: 18, color: AppColors.navy600))
                        ]))));
          }),
      if (_category == 'Other')
        Padding(
            padding: const EdgeInsets.only(top: 20),
            child:
                _field('Service specialization (optional)', _customCategory)),
    ]);
  }

  Widget _basic() => Column(children: [
        Center(
            child: Column(children: [
          _photo == null
              ? WorkerImage(
                  url: _profile!.text('profilePicture'), size: 90, avatar: true)
              : ClipOval(
                  child: Image.memory(_photo!,
                      width: 90, height: 90, fit: BoxFit.cover)),
          TextButton.icon(
              onPressed: _pickPhoto,
              icon: const Icon(Icons.photo_camera_outlined, size: 18),
              label: const Text('Upload Photo')),
        ])),
        const SizedBox(height: 16),
        _field('Full Name *', _name, validator: _required),
        WorkerCard(
            child: Row(children: [
          const Icon(Icons.phone_outlined, color: AppColors.textSecondary),
          const SizedBox(width: 12),
          Expanded(child: Text(_profile!.text('phone'))),
          const Text('Verified', style: TextStyle(color: AppColors.cyan700))
        ])),
        const Padding(
            padding: EdgeInsets.only(bottom: 16),
            child: Text(
                'Your verified phone number is managed with your account.',
                style:
                    TextStyle(fontSize: 12, color: AppColors.textSecondary))),
        _field('Email Address (optional)', _email,
            keyboard: TextInputType.emailAddress, validator: (value) {
          if (value == null || value.trim().isEmpty) {
            return _profile!.text('email').isEmpty
                ? null
                : 'Enter your email address';
          }
          try {
            normalizeIdentifier(value);
            return value.contains('@') ? null : 'Enter a valid email address';
          } catch (_) {
            return 'Enter a valid email address';
          }
        }),
        _field('City / Service Area *', _city, validator: _required),
        _field('Address / Service Location (optional)', _address),
        TextFormField(
            controller: _bio,
            maxLines: 4,
            maxLength: 300,
            decoration: const InputDecoration(
                labelText: 'Professional Bio *', alignLabelWithHint: true),
            validator: _required),
      ]);
  Widget _skillSelection() {
    final suggestions = serviceCategories
        .where((c) => c.name == _category)
        .expand((c) => c.skills)
        .toSet();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Common Skills', style: Theme.of(context).textTheme.titleSmall),
      const SizedBox(height: 12),
      Wrap(
          spacing: 8,
          runSpacing: 8,
          children: {...suggestions, ..._skills}
              .map((skill) => FilterChip(
                  label: Text(skill),
                  selected: _skills.contains(skill),
                  selectedColor: AppColors.cyan50,
                  checkmarkColor: AppColors.navy600,
                  onSelected: (selected) => setState(() {
                        if (selected) {
                          _skills.add(skill);
                        } else {
                          _skills.remove(skill);
                        }
                      })))
              .toList()),
      TextButton.icon(
          onPressed: () async {
            final value =
                await _askText('Add a specialization', label: 'Skill');
            if (mounted && value != null) setState(() => _skills.add(value));
          },
          icon: const Icon(Icons.add),
          label: const Text('Other (Specify)')),
      const SizedBox(height: 24),
      Text('Your Selected Skills',
          style: Theme.of(context).textTheme.titleSmall),
      const SizedBox(height: 12),
      if (_skills.isEmpty)
        const Text('Choose your skills above or add a specialization.'),
      Wrap(
          spacing: 8,
          children: _skills
              .map((skill) => InputChip(
                  label: Text(skill),
                  backgroundColor: AppColors.navy50,
                  onDeleted: () => setState(() => _skills.remove(skill))))
              .toList()),
      const SizedBox(height: 24),
      _field('Hourly Rate (PKR, optional)', _rate,
          keyboard: const TextInputType.numberWithOptions(decimal: true),
          validator: (value) => _nonNegative(value,
              optional: _profile!.data['hourlyRate'] == null)),
    ]);
  }

  Widget _experience() =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _field('Years of Experience *', _years,
            keyboard: const TextInputType.numberWithOptions(decimal: true),
            validator: _nonNegative),
        const WorkerCard(
            child: Row(children: [
          Icon(Icons.work_outline, color: AppColors.navy600),
          SizedBox(width: 12),
          Expanded(
              child: Text(
                  'New to professional work? Enter 0 years and add examples of your work in the next step.'))
        ])),
        const SizedBox(height: 12),
        const Text('Work History & Qualifications',
            style: TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        const Text(
            'Detailed employment records and qualifications cannot be saved yet. Your experience in years and portfolio are included on your profile.',
            style: TextStyle(color: AppColors.textSecondary)),
      ]);
  Widget _gallery() => Column(children: [
        SecondaryButton(
            label: 'Add work photo',
            prefixIcon: const Icon(Icons.add_photo_alternate_outlined),
            onPressed: _uploadWork),
        const SizedBox(height: 8),
        const Text('JPG, PNG or WebP · up to 5 MB per photo',
            style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
        const SizedBox(height: 20),
        if (_portfolio.isEmpty)
          const WorkerCard(
              child:
                  Text('No work photos yet. You can add them now or later.')),
        GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _portfolio.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                childAspectRatio: 0.75),
            itemBuilder: (_, i) {
              final item = _portfolio[i];
              return Column(children: [
                Expanded(
                    child: Stack(fit: StackFit.expand, children: [
                  WorkerImage(url: item['image']?.toString() ?? ''),
                  Positioned(
                      top: 0,
                      right: 0,
                      child: IconButton.filledTonal(
                          tooltip: 'Remove work photo',
                          onPressed: () => _removeWork(item),
                          icon: const Icon(Icons.delete_outline, size: 18)))
                ])),
                const SizedBox(height: 4),
                Text(item['title']?.toString() ?? 'Work photo',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 11))
              ]);
            }),
      ]);
  Widget _availability() => Column(children: [
        for (final day in weekDays)
          WorkerCard(
              child: Column(children: [
            Row(children: [
              Expanded(
                  child: Text('${day[0].toUpperCase()}${day.substring(1)}',
                      style: const TextStyle(fontWeight: FontWeight.w600))),
              Switch(
                  value: _schedule[day]!.available,
                  activeThumbColor: AppColors.cyan500,
                  onChanged: (value) =>
                      setState(() => _schedule[day]!.available = value))
            ]),
            if (_schedule[day]!.available)
              Row(children: [
                Expanded(
                    child: OutlinedButton(
                        onPressed: () => _chooseTime(day, true),
                        child: Text('From ${_schedule[day]!.from}'))),
                const SizedBox(width: 12),
                Expanded(
                    child: OutlinedButton(
                        onPressed: () => _chooseTime(day, false),
                        child: Text('To ${_schedule[day]!.to}')))
              ])
            else
              const Align(
                  alignment: Alignment.centerLeft,
                  child: Text('Unavailable',
                      style: TextStyle(color: AppColors.textSecondary))),
            if (_schedule[day]!.validate() != null)
              Text(_schedule[day]!.validate()!,
                  style: const TextStyle(color: AppColors.error, fontSize: 12)),
          ])),
        const WorkerCard(
            child: Row(children: [
          Icon(Icons.info_outline, color: AppColors.cyan700),
          SizedBox(width: 10),
          Expanded(
              child: Text(
                  'Set one working time range per day. You can update your availability anytime from your profile.'))
        ])),
      ]);
  void _back() {
    if (_editing || _step == 0) {
      if (Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
      } else {
        Navigator.of(context).pushReplacementNamed(AppRoutes.home);
      }
    } else {
      setState(() => _step--);
    }
  }

  @override
  Widget build(BuildContext context) {
    Widget content;
    if (_error != null) {
      content = WorkerError(error: _error!, retry: _load);
    } else if (_profile == null) {
      content = const Center(child: CircularProgressIndicator());
    } else {
      final section = switch (_step) {
        0 => _categories(),
        1 => _basic(),
        2 => _skillSelection(),
        3 => _experience(),
        4 => _gallery(),
        5 => _availability(),
        _ => WorkerProfileBody(
            profile: _profile!,
            showReviews: () => Navigator.of(context)
                .pushNamed(AppRoutes.workerReviews, arguments: _profile!.id))
      };
      content = SingleChildScrollView(
          key: ValueKey(_step),
          padding: const EdgeInsets.all(20),
          child: Form(
              key: _form,
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_titles[_step],
                        style: Theme.of(context)
                            .textTheme
                            .headlineSmall
                            ?.copyWith(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 8),
                    Text(_subtitles[_step],
                        style: const TextStyle(color: AppColors.textSecondary)),
                    const SizedBox(height: 24),
                    section,
                  ])));
    }
    return PopScope(
        canPop: !_busy && (_step == 0 || _editing),
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop && !_busy) _back();
        },
        child: WorkerPage(
            title: _step == 6 ? 'Profile Preview' : 'Worker Profile Setup',
            step: (_step + 1).clamp(1, 6),
            onBack: _busy ? () {} : _back,
            footer: _profile == null
                ? null
                : Row(children: [
                    Expanded(
                        child: SecondaryButton(
                            label: 'Back', onPressed: _busy ? null : _back)),
                    const SizedBox(width: 12),
                    Expanded(
                        flex: 2,
                        child: PrimaryButton(
                            label: _editing
                                ? 'Save changes'
                                : _step == 6
                                    ? 'Finish setup'
                                    : 'Continue',
                            isLoading: _busy,
                            onPressed: _save,
                            backgroundColor:
                                _step == 6 ? AppColors.cyan700 : null)),
                  ]),
            child: AbsorbPointer(absorbing: _busy, child: content)));
  }
}

class _WorkerTextDialog extends StatefulWidget {
  final String title;
  final String label;
  const _WorkerTextDialog({required this.title, required this.label});
  @override
  State<_WorkerTextDialog> createState() => _WorkerTextDialogState();
}

class _WorkerTextDialogState extends State<_WorkerTextDialog> {
  final _controller = TextEditingController();
  final _form = GlobalKey<FormState>();
  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
          title: Text(widget.title),
          content: Form(
              key: _form,
              child: TextFormField(
                  controller: _controller,
                  autofocus: true,
                  maxLength: 100,
                  decoration: InputDecoration(labelText: widget.label),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Enter ${widget.label}'
                      : null)),
          actions: [
            TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Cancel')),
            TextButton(
                onPressed: () {
                  if (_form.currentState!.validate()) {
                    Navigator.of(context).pop(_controller.text.trim());
                  }
                },
                child: const Text('Add'))
          ]);
}
