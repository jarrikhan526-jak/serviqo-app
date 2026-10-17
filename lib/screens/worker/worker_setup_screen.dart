import '../../widgets/mobile_page.dart';
import '../../widgets/serviqo_ui.dart';
import '../../widgets/service_glyphs.dart';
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
    'What service do you provide?',
    'Build your professional profile',
    'What are your specialties?',
    'Your work experience',
    'Showcase your recent work',
    'When are you available?',
    'Profile Preview'
  ];
  static const _subtitles = [
    'Choose your main service category to get started.',
    'Help customers get to know you and your work.',
    'Select the services you offer.',
    'Show customers the experience behind your skills.',
    'Upload photos of previous work to showcase your skills and quality.',
    'Set your usual working days and hours.',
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
          bool readOnly = false,
          IconData? icon}) =>
      Padding(
          padding: const EdgeInsets.only(bottom: 18),
          child: AppTextField(
              label: label,
              hintText: label.replaceAll(' (optional)', ''),
              controller: controller,
              prefixIcon: Icon(
                  icon ??
                      (label.contains('Name')
                          ? Icons.person_outline_rounded
                          : label.contains('Email')
                              ? Icons.mail_outline_rounded
                              : label.contains('Rate')
                                  ? Icons.account_balance_wallet_outlined
                                  : label.contains('xperience')
                                      ? Icons.work_outline_rounded
                                      : Icons.location_on_outlined),
                  size: 22,
                  color: AppColors.navy600),
              validator: validator,
              keyboardType: keyboard,
              readOnly: readOnly));

  Widget _fieldLabel(String text) => Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(text, style: SqText.label));

  Widget _categories() {
    final choices = [
      ...serviceCategories,
      if (_category.isNotEmpty &&
          !serviceCategories.any((c) => c.name == _category))
        ServiceCategory(_category, Icons.home_repair_service, [])
    ];
    return Column(children: [
      LayoutBuilder(builder: (context, box) {
        final columns = box.maxWidth >= 300 &&
                MediaQuery.textScalerOf(context).scale(14) <= 18
            ? 2
            : 1;
        return Wrap(
            spacing: 12,
            runSpacing: 12,
            children: choices
                .map((category) => SizedBox(
                    width: (box.maxWidth - 12 * (columns - 1)) / columns,
                    child: SelectionTile(
                        label: category.name,
                        icon: category.icon,
                        glyphCategory: category.name,
                        selected: _category == category.name,
                        onTap: () =>
                            setState(() => _category = category.name))))
                .toList());
      }),
      if (_category == 'Other')
        Padding(
            padding: const EdgeInsets.only(top: 20),
            child:
                _field('Service specialization (optional)', _customCategory)),
      const SizedBox(height: 20),
      const SqInfoBanner(text: 'You can update your services later.')
    ]);
  }

  String get _localPhone {
    final phone = _profile!.text('phone').replaceAll(' ', '');
    final local = phone.startsWith('+92') ? phone.substring(3) : phone;
    return local.length == 10
        ? '${local.substring(0, 3)} ${local.substring(3)}'
        : local;
  }

  Widget _basic() =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Center(
            child: Column(children: [
          Semantics(
              button: true,
              label: 'Upload profile photo',
              child: GestureDetector(
                  onTap: _pickPhoto,
                  child: Stack(clipBehavior: Clip.none, children: [
                    Container(
                        width: 96,
                        height: 96,
                        clipBehavior: Clip.antiAlias,
                        decoration: BoxDecoration(
                            color: AppColors.navy50,
                            shape: BoxShape.circle,
                            border: Border.all(color: AppColors.border)),
                        child: _photo != null
                            ? Image.memory(_photo!, fit: BoxFit.cover)
                            : _profile!.text('profilePicture').isNotEmpty
                                ? WorkerImage(
                                    url: _profile!.text('profilePicture'),
                                    size: 96,
                                    avatar: true)
                                : const Icon(Icons.photo_camera_outlined,
                                    size: 36, color: AppColors.navy600)),
                    Positioned(
                        right: -2,
                        bottom: 2,
                        child: Container(
                            width: 28,
                            height: 28,
                            decoration: BoxDecoration(
                                color: AppColors.cyan500,
                                shape: BoxShape.circle,
                                border:
                                    Border.all(color: Colors.white, width: 2)),
                            child: const Icon(Icons.add_rounded,
                                size: 18, color: Colors.white))),
                  ]))),
          TextButton(
              onPressed: _pickPhoto,
              style: TextButton.styleFrom(
                  foregroundColor: AppColors.textSecondary),
              child: Text(
                  _photo != null || _profile!.text('profilePicture').isNotEmpty
                      ? 'Change photo'
                      : 'Upload Photo',
                  style: const TextStyle(
                      fontSize: 14, fontWeight: FontWeight.w500))),
          if (_category.isNotEmpty)
            InkWell(
                onTap: _editing ? null : () => setState(() => _step = 0),
                borderRadius: BorderRadius.circular(24),
                child: Container(
                    padding: const EdgeInsets.fromLTRB(14, 9, 14, 9),
                    decoration: BoxDecoration(
                        color: AppColors.cyan50,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                            color: AppColors.cyan500.withValues(alpha: .35))),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      ServiceGlyph(category: _category, size: 20),
                      const SizedBox(width: 10),
                      Flexible(
                          child: Text(_category,
                              style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.navy900))),
                      if (!_editing) ...[
                        const SizedBox(width: 10),
                        const Icon(Icons.edit_outlined,
                            size: 17, color: AppColors.navy600),
                      ],
                    ]))),
        ])),
        const SizedBox(height: 22),
        Row(children: [
          const Expanded(child: Text('Profile details', style: SqText.section)),
          Flexible(
              child: Text('Profile ${_profile!.completion}% complete',
                  textAlign: TextAlign.right, style: SqText.caption)),
        ]),
        const SizedBox(height: 10),
        ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
                value: _profile!.completion / 100,
                minHeight: 6,
                color: AppColors.cyan500,
                backgroundColor: const Color(0xFFE3E6F3))),
        const SizedBox(height: 20),
        _field('Full Name', _name, validator: _required),
        _fieldLabel('Phone Number'),
        Semantics(
            label: 'Verified phone number $_localPhone',
            child: Container(
                height: 56,
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.border)),
                child: Row(children: [
                  const SizedBox(width: 16),
                  const Icon(Icons.phone_outlined,
                      size: 22, color: AppColors.navy600),
                  const SizedBox(width: 12),
                  Container(
                      color: AppColors.navy50,
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      alignment: Alignment.center,
                      child: const Text('PK +92',
                          style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: AppColors.navy900))),
                  const SizedBox(width: 12),
                  Expanded(
                      child: Text(_localPhone,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w500,
                              color: AppColors.navy900))),
                  const Icon(Icons.check_circle_rounded,
                      size: 24, color: AppColors.cyan500),
                  const SizedBox(width: 14),
                ]))),
        const Padding(
            padding: EdgeInsets.fromLTRB(2, 6, 0, 18),
            child: Text('Your verified number is managed with your account.',
                style: SqText.caption)),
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
        _field('City / Service Area', _city, validator: _required),
        _field('Address / Service Location (optional)', _address,
            icon: Icons.home_outlined),
        _fieldLabel('Professional Bio'),
        TextFormField(
            controller: _bio,
            maxLines: 4,
            minLines: 3,
            maxLength: 300,
            style: const TextStyle(
                fontSize: 15, height: 1.45, color: AppColors.navy900),
            decoration: const InputDecoration(
                hintText: 'Professional Bio',
                prefixIcon: Padding(
                    padding: EdgeInsets.only(bottom: 44),
                    child: Icon(Icons.article_outlined, size: 22))),
            validator: _required),
      ]);

  Widget _skillSelection() {
    final suggestions = serviceCategories
        .where((c) => c.name == _category)
        .expand((c) => c.skills)
        .toSet();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Container(
          padding: const EdgeInsets.fromLTRB(14, 9, 18, 9),
          decoration: BoxDecoration(
              color: AppColors.navy50,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: AppColors.border)),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            ServiceGlyph(category: _category, size: 20),
            const SizedBox(width: 10),
            Flexible(
                child: Text(_category.toUpperCase(),
                    style: const TextStyle(
                        fontSize: 14,
                        letterSpacing: .6,
                        fontWeight: FontWeight.w700,
                        color: AppColors.navy600))),
          ])),
      const SizedBox(height: 22),
      const Text('Select your skills', style: SqText.section),
      const SizedBox(height: 12),
      LayoutBuilder(builder: (context, box) {
        final columns = box.maxWidth >= 320 &&
                MediaQuery.textScalerOf(context).scale(14) <= 18
            ? 2
            : 1;
        return Wrap(
            spacing: 10,
            runSpacing: 10,
            children: {...suggestions, ..._skills}
                .map((skill) => SizedBox(
                    width: (box.maxWidth - 10 * (columns - 1)) / columns,
                    child: SelectionTile(
                        label: skill,
                        dense: true,
                        icon: skillIcon(skill),
                        selected: _skills.contains(skill),
                        onTap: () => setState(() {
                              if (!_skills.add(skill)) _skills.remove(skill);
                            }))))
                .toList());
      }),
      const SizedBox(height: 16),
      Text.rich(
          TextSpan(children: [
            TextSpan(
                text: '${_skills.length}',
                style: const TextStyle(
                    color: AppColors.cyan700, fontWeight: FontWeight.w800)),
            TextSpan(
                text: _skills.length == 1
                    ? ' skill selected'
                    : ' skills selected'),
          ]),
          style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary)),
      const SizedBox(height: 14),
      Material(
          color: AppColors.surface,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: const BorderSide(color: AppColors.border)),
          child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () async {
                final value =
                    await _askText('Add a specialization', label: 'Skill');
                if (mounted && value != null) {
                  setState(() => _skills.add(value));
                }
              },
              child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                  child: Row(children: [
                    Icon(Icons.add_circle_outline_rounded,
                        size: 26, color: AppColors.navy600),
                    SizedBox(width: 14),
                    Expanded(
                        child: Text('Add another skill',
                            style: TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w600,
                                color: AppColors.navy500))),
                  ])))),
      const SizedBox(height: 22),
      _field('Hourly Rate (PKR, optional)', _rate,
          keyboard: const TextInputType.numberWithOptions(decimal: true),
          validator: (value) => _nonNegative(value,
              optional: _profile!.data['hourlyRate'] == null)),
    ]);
  }

  Widget _experience() =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _field('Years of experience', _years,
            keyboard: const TextInputType.numberWithOptions(decimal: true),
            validator: _nonNegative),
        const SizedBox(height: 4),
        const Text('Work history & qualifications', style: SqText.section),
        const SizedBox(height: 4),
        const Text('Previous roles, certificates and education.',
            style: SqText.meta),
        const SizedBox(height: 12),
        const DashedPanel(
            color: AppColors.surface,
            borderColor: Color(0xFFC5CBE6),
            padding: EdgeInsets.all(16),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              SqIconBox(icon: Icons.business_outlined, size: 48),
              SizedBox(width: 14),
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Text('Not available yet', style: SqText.cardTitle),
                    SizedBox(height: 4),
                    Text(
                        'Detailed employment records and qualifications cannot be saved yet. Your years of experience and portfolio appear on your profile.',
                        style: SqText.caption),
                  ])),
            ])),
        const SizedBox(height: 16),
        const SqInfoBanner(
            text:
                'New to professional work? Enter 0 years and add examples of your work in the next step.'),
      ]);

  Widget _gallery() =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        DashedPanel(
            child: Column(children: [
          const SqIconBox(
              icon: Icons.add_photo_alternate_outlined, size: 68, teal: true),
          const SizedBox(height: 14),
          const Text('Add work photos', style: SqText.section),
          const SizedBox(height: 4),
          const Text('JPG, PNG or WebP · up to 5 MB per photo',
              textAlign: TextAlign.center, style: SqText.caption),
          const SizedBox(height: 16),
          SqPillButton(
              label: 'Add work photo',
              icon: Icons.photo_library_outlined,
              onTap: _uploadWork),
        ])),
        const SizedBox(height: 22),
        Text('Your work (${_portfolio.length})', style: SqText.section),
        const SizedBox(height: 12),
        if (_portfolio.isEmpty)
          const SqCard(
              child: Text('No work photos yet. You can add them now or later.',
                  style: SqText.meta)),
        GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _portfolio.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                mainAxisExtent: 210),
            itemBuilder: (_, i) {
              final item = _portfolio[i];
              return Column(children: [
                Expanded(
                    child: Stack(fit: StackFit.expand, children: [
                  WorkerImage(url: item['image']?.toString() ?? ''),
                  Positioned(
                      top: 6,
                      right: 6,
                      child: Material(
                          color: Colors.white,
                          shape: const CircleBorder(),
                          child: IconButton(
                              tooltip: 'Remove work photo',
                              visualDensity: VisualDensity.compact,
                              onPressed: () => _removeWork(item),
                              icon: const Icon(Icons.close_rounded,
                                  size: 18, color: AppColors.navy900)))),
                ])),
                const SizedBox(height: 6),
                Text(item['title']?.toString() ?? 'Work photo',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: SqText.caption)
              ]);
            }),
      ]);

  Widget _timeBox(String day, bool start) {
    final schedule = _schedule[day]!;
    final enabled = schedule.available;
    return Semantics(
        button: enabled,
        label: '${start ? 'Start' : 'End'} time for $day',
        child: Material(
            color: enabled ? AppColors.surface : const Color(0xFFF0F2FA),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
                side: const BorderSide(color: AppColors.border)),
            child: InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: enabled ? () => _chooseTime(day, start) : null,
                child: Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
                    child: Row(children: [
                      Expanded(
                          child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                  enabled
                                      ? formatClock(
                                          start ? schedule.from : schedule.to)
                                      : '--:--',
                                  maxLines: 1,
                                  style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w500,
                                      color: enabled
                                          ? AppColors.navy900
                                          : AppColors.textSecondary)))),
                      const SizedBox(width: 2),
                      Icon(Icons.keyboard_arrow_down_rounded,
                          size: 18,
                          color: enabled
                              ? AppColors.navy600
                              : AppColors.textSecondary),
                    ])))));
  }

  Widget _availability() => Column(children: [
        SqCard(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
            child: LayoutBuilder(builder: (context, box) {
              final wide = box.maxWidth >= 300 &&
                  MediaQuery.textScalerOf(context).scale(14) <= 15;
              return Column(children: [
                for (final day in weekDays) ...[
                  _dayRow(day, wide),
                  if (day != weekDays.last)
                    const Divider(height: 1, color: AppColors.border),
                ]
              ]);
            })),
        const SizedBox(height: 4),
        const SqInfoBanner(
            icon: Icons.schedule_rounded,
            text:
                'You can change your availability anytime. One working time range is supported per day.'),
      ]);

  Widget _dayRow(String day, bool wide) {
    final schedule = _schedule[day]!;
    final name = Text(day[0].toUpperCase() + day.substring(1),
        maxLines: 1,
        style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: AppColors.navy900));
    final status = Text(schedule.available ? 'Available' : 'Unavailable',
        style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: schedule.available
                ? AppColors.cyan700
                : AppColors.textSecondary));
    final toggle = SizedBox(
        width: 46,
        height: 30,
        child: FittedBox(
            child: Switch(
                value: schedule.available,
                onChanged: (value) =>
                    setState(() => schedule.available = value))));
    final times = Row(children: [
      Expanded(child: _timeBox(day, true)),
      const Padding(
          padding: EdgeInsets.symmetric(horizontal: 5),
          child: Text('–', style: TextStyle(color: AppColors.textSecondary))),
      Expanded(child: _timeBox(day, false)),
    ]);
    return Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Column(children: [
          if (wide)
            Row(children: [
              SizedBox(
                  width: 84,
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [name, const SizedBox(height: 2), status])),
              toggle,
              const SizedBox(width: 10),
              Expanded(child: times),
            ])
          else ...[
            Row(children: [
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [name, status])),
              toggle,
            ]),
            const SizedBox(height: 8),
            times,
          ],
          if (schedule.validate() != null)
            Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(schedule.validate()!,
                    style: const TextStyle(
                        fontSize: 12.5, color: AppColors.error))),
        ]));
  }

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
    final preview = _step == 6;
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
            edit: (step) => setState(() => _step = step),
            showReviews: () => Navigator.of(context)
                .pushNamed(AppRoutes.workerReviews, arguments: _profile!.id))
      };
      content = SingleChildScrollView(
          key: ValueKey(_step),
          padding:
              EdgeInsets.fromLTRB(Sq.gutter, preview ? 14 : 22, Sq.gutter, 20),
          child: Form(
              key: _form,
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (!preview) ...[
                      if (_step == 5) ...[
                        const SqIconBox(icon: Icons.schedule_rounded, size: 60),
                        const SizedBox(height: 18),
                      ],
                      SqPageHeading(
                          title: _titles[_step],
                          subtitle: _step == 2 && _category.isNotEmpty
                              ? 'Select the ${_category.toLowerCase()} services you offer.'
                              : _subtitles[_step]),
                      const SizedBox(height: 22),
                    ],
                    section,
                  ])));
    }
    return PopScope(
        canPop: !_busy && (_step == 0 || _editing),
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop && !_busy) _back();
        },
        child: WorkerPage(
            title: preview ? 'Profile Preview' : 'Worker Setup',
            centerTitle: preview,
            badge: preview ? null : 'Worker setup',
            badgeIcon: Icons.handyman_outlined,
            trailing: preview && _profile != null
                ? SqIconButton(
                    icon: Icons.edit_outlined,
                    tooltip: 'Edit profile',
                    onTap: _busy ? null : () => setState(() => _step = 1))
                : null,
            step: preview ? null : (_step + 1).clamp(1, 6),
            onBack: _busy ? () {} : _back,
            footer: _profile == null
                ? null
                : preview
                    ? Row(children: [
                        Expanded(
                            child: SqSecondaryButton(
                                label: 'Edit Profile',
                                onPressed: _busy
                                    ? null
                                    : () => setState(() => _step = 1))),
                        const SizedBox(width: 12),
                        Expanded(
                            child: SqPrimaryButton(
                                label: 'Finish setup',
                                teal: true,
                                loading: _busy,
                                onPressed: _save)),
                      ])
                    : SqPrimaryButton(
                        label: _editing
                            ? 'Save changes'
                            : _step == 1
                                ? 'Save & Continue'
                                : 'Continue',
                        loading: _busy,
                        onPressed: _save),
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
