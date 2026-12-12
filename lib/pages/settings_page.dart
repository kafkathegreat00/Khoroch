// ignore_for_file: type=lint, deprecated_member_use
import 'package:flutter/material.dart';
import 'dart:convert';

import 'package:flutter/services.dart';

import '../services/groq.dart';
import '../services/store.dart';
import '../theme/tokens.dart';
import '../widgets/app_icons.dart';
import '../widgets/kit.dart';
import '../widgets/motion.dart';

/// Settings — calm standard register (hero screens expressive,
/// settings calm). Name, profile pic, budget, theme, AI key,
/// export, replay landing, credit.
class SettingsPage extends StatefulWidget {
  final Store store;
  const SettingsPage({super.key, required this.store});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  late final _name = TextEditingController(text: widget.store.userName);
  late final _budget = TextEditingController(
    text: widget.store.monthlyBudget > 0
        ? '${widget.store.monthlyBudget.round()}'
        : '',
  );
  late final _key = TextEditingController(text: widget.store.groqApiKey);
  bool _testing = false;
  String? _testResult;
  bool _testOk = false;

  Store get store => widget.store;

  @override
  void dispose() {
    _name.dispose();
    _budget.dispose();
    _key.dispose();
    super.dispose();
  }

  // Native gallery pick (MainActivity MethodChannel) — the
  // image_picker plugin's Android lint crashed release builds.
  static const _picChannel = MethodChannel('khoroch/profile_pic');

  Future<void> _pickProfilePic() async {
    try {
      final bytes = await _picChannel.invokeMethod<Uint8List>('pickImage');
      if (bytes == null || bytes.isEmpty) return;
      await store.setProfilePic(base64Encode(bytes));
      _snack('Profile pic saved');
    } catch (_) {
      _snack('Upload failed — try again');
    }
  }

  /// Pencil on the profile pic: change or remove the photo.
  Future<void> _editProfilePic() async {
    if (store.profilePicBase64.isEmpty) {
      await _pickProfilePic();
      return;
    }
    final ink = InkTone.of(context);
    final choice = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: ink.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(DTRadius.xl)),
      ),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(K.margin, K.s20, K.margin, K.s20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Profile picture',
                  style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: DTSpacing.lg),
              _rowButton(context, Icons.photo_camera_outlined, 'Change photo',
                  () => Navigator.of(context).pop('change')),
              const SizedBox(height: DTSpacing.sm),
              _rowButton(context, Icons.delete_outline, 'Remove photo',
                  () => Navigator.of(context).pop('remove')),
            ],
          ),
        ),
      ),
    );
    if (choice == 'change') {
      await _pickProfilePic();
    } else if (choice == 'remove') {
      await store.setProfilePic('');
      _snack('Profile pic removed');
    }
  }

  void _snack(String message) {
    final m = ScaffoldMessenger.of(context);
    m.hideCurrentSnackBar();
    m.showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _testKey() async {
    setState(() {
      _testing = true;
      _testResult = null;
    });
    await store.setGroqKey(_key.text);
    final result = await GroqService(
      store.groqApiKey,
      preferredModel: store.groqModel.isEmpty ? null : store.groqModel,
      onModelUsed: (m) => store.setGroqModel(m),
    ).testKeyDetailed();
    if (!mounted) return;
    setState(() {
      _testing = false;
      _testOk = result.error == null;
      _testResult = result.error ??
          'Works${result.model != null ? ' · ${result.model}' : ''}';
    });
  }

  /// Set/change PIN. Changing needs the current PIN first.
  /// First-time setup also sets the security question used
  /// for forgot-PIN recovery.
  Future<void> _pinDialog(BuildContext context) async {
    final current = TextEditingController();
    final pin = TextEditingController();
    final confirm = TextEditingController();
    final question = TextEditingController(text: store.securityQuestion);
    final answer = TextEditingController();
    final ink = InkTone.of(context);
    final needQuestion = !store.hasSecurityQuestion;
    String? error;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setLocal) => AlertDialog(
          title: Text(store.pinSet ? 'Change PIN' : 'Set PIN'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (store.pinSet) ...[
                  Text('Current PIN',
                      style: Theme.of(context).textTheme.labelLarge),
                  const SizedBox(height: DTSpacing.sm),
                  TextField(
                    controller: current,
                    keyboardType: TextInputType.number,
                    obscureText: true,
                    maxLength: 4,
                    autofocus: true,
                    decoration: const InputDecoration(hintText: '••••'),
                  ),
                  const SizedBox(height: DTSpacing.xl),
                ],
                Text('New 4-digit PIN',
                    style: Theme.of(context).textTheme.labelLarge),
                const SizedBox(height: DTSpacing.sm),
                TextField(
                  controller: pin,
                  keyboardType: TextInputType.number,
                  obscureText: true,
                  maxLength: 4,
                  autofocus: !store.pinSet,
                  decoration: const InputDecoration(hintText: '••••'),
                ),
                const SizedBox(height: DTSpacing.xl),
                Text('Confirm PIN',
                    style: Theme.of(context).textTheme.labelLarge),
                const SizedBox(height: DTSpacing.sm),
                TextField(
                  controller: confirm,
                  keyboardType: TextInputType.number,
                  obscureText: true,
                  maxLength: 4,
                  decoration: const InputDecoration(hintText: '••••'),
                ),
                if (needQuestion) ...[
                  const SizedBox(height: DTSpacing.xl),
                  Text('Security question (for forgot PIN)',
                      style: Theme.of(context).textTheme.labelLarge),
                  const SizedBox(height: DTSpacing.sm),
                  TextField(
                    controller: question,
                    decoration: const InputDecoration(
                        hintText: 'e.g. My first school name?'),
                  ),
                  const SizedBox(height: DTSpacing.xl),
                  Text('Answer', style: Theme.of(context).textTheme.labelLarge),
                  const SizedBox(height: DTSpacing.sm),
                  TextField(
                    controller: answer,
                    decoration: const InputDecoration(
                        hintText: 'Only you should know this'),
                  ),
                ],
                if (error != null) ...[
                  const SizedBox(height: DTSpacing.md),
                  Text(error!,
                      style: Theme.of(context)
                          .textTheme
                          .bodyMedium
                          ?.copyWith(color: ink.danger)),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text('Cancel', style: TextStyle(color: ink.textMuted)),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: ink.lime,
                foregroundColor: ink.onLime,
                shape:
                    const RoundedRectangleBorder(borderRadius: DTShape.button),
              ),
              onPressed: () {
                String? e;
                if (store.pinSet && !store.verifyPin(current.text)) {
                  e = 'Current PIN is wrong.';
                } else if (pin.text.length != 4 ||
                    int.tryParse(pin.text) == null) {
                  e = 'PIN must be 4 digits.';
                } else if (pin.text != confirm.text) {
                  e = 'PINs do not match.';
                } else if (needQuestion &&
                    (question.text.trim().isEmpty ||
                        answer.text.trim().isEmpty)) {
                  e = 'Add a security question and answer.';
                }
                if (e != null) {
                  setLocal(() => error = e);
                } else {
                  Navigator.of(context).pop(true);
                }
              },
              child: const Text('Save PIN'),
            ),
          ],
        ),
      ),
    );
    if (ok != true) return;
    await store.setPin(pin.text);
    if (needQuestion) {
      await store.setSecurityQuestion(question.text, answer.text);
    }
    _snack('PIN saved — it locks when you open the app.');
  }

  /// Ask for the current PIN; returns true when correct.
  Future<bool> _confirmCurrentPin(String title) async {
    final current = TextEditingController();
    final ink = InkTone.of(context);
    String? error;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setLocal) => AlertDialog(
          title: Text(title),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Enter your current PIN to continue.',
                  style: Theme.of(context).textTheme.bodyMedium),
              const SizedBox(height: DTSpacing.md),
              TextField(
                controller: current,
                keyboardType: TextInputType.number,
                obscureText: true,
                maxLength: 4,
                autofocus: true,
                decoration: const InputDecoration(hintText: '••••'),
              ),
              if (error != null) ...[
                const SizedBox(height: DTSpacing.md),
                Text(error!,
                    style: Theme.of(context)
                        .textTheme
                        .bodyMedium
                        ?.copyWith(color: ink.danger)),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text('Cancel', style: TextStyle(color: ink.textMuted)),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: ink.lime,
                foregroundColor: ink.onLime,
                shape:
                    const RoundedRectangleBorder(borderRadius: DTShape.button),
              ),
              onPressed: () {
                if (store.verifyPin(current.text)) {
                  Navigator.of(context).pop(true);
                } else {
                  setLocal(() => error = 'Wrong PIN.');
                }
              },
              child: const Text('Continue'),
            ),
          ],
        ),
      ),
    );
    return ok == true;
  }

  Future<void> _removePin() async {
    if (!await _confirmCurrentPin('Remove PIN')) return;
    await store.removePin();
    _snack('PIN removed — the app will not lock.');
  }

  Future<void> _changeSecurityQuestion() async {
    if (!await _confirmCurrentPin('Security question')) return;
    if (!mounted) return;
    final question = TextEditingController(text: store.securityQuestion);
    final answer = TextEditingController();
    final ink = InkTone.of(context);
    String? error;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setLocal) => AlertDialog(
          title: const Text('Security question'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Used on the lock screen if you forget your PIN.',
                  style: Theme.of(context).textTheme.bodyMedium),
              const SizedBox(height: DTSpacing.md),
              Text('Question', style: Theme.of(context).textTheme.labelLarge),
              const SizedBox(height: DTSpacing.sm),
              TextField(
                controller: question,
                autofocus: true,
                decoration: const InputDecoration(
                    hintText: 'e.g. My first school name?'),
              ),
              const SizedBox(height: DTSpacing.xl),
              Text('Answer', style: Theme.of(context).textTheme.labelLarge),
              const SizedBox(height: DTSpacing.sm),
              TextField(
                controller: answer,
                decoration: const InputDecoration(
                    hintText: 'Only you should know this'),
              ),
              if (error != null) ...[
                const SizedBox(height: DTSpacing.md),
                Text(error!,
                    style: Theme.of(context)
                        .textTheme
                        .bodyMedium
                        ?.copyWith(color: ink.danger)),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text('Cancel', style: TextStyle(color: ink.textMuted)),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: ink.lime,
                foregroundColor: ink.onLime,
                shape:
                    const RoundedRectangleBorder(borderRadius: DTShape.button),
              ),
              onPressed: () {
                if (question.text.trim().isEmpty ||
                    answer.text.trim().isEmpty) {
                  setLocal(() => error = 'Add a security question and answer.');
                } else {
                  Navigator.of(context).pop(true);
                }
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    if (ok == true) {
      await store.setSecurityQuestion(question.text, answer.text);
      _snack('Security question saved.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final ink = InkTone.of(context);
    final theme = Theme.of(context);
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) => Scaffold(
        appBar: AppBar(title: const Text('Settings')),
        body: ListView(
          padding: const EdgeInsets.only(bottom: 96), // clear floating menu
          children: [
            FadeUp(
              child: _card(
                context,
                children: [
                  Text('You', style: theme.textTheme.titleLarge),
                  const SizedBox(height: DTSpacing.xl),
                  Row(
                    children: [
                      // Profile pic with a small pencil overlay
                      // (Salman v10.2.1): no edit buttons around
                      // it — tap the pencil to change/remove.
                      Stack(
                        clipBehavior: Clip.none,
                        children: [
                          ProfileAvatar(
                              base64: store.profilePicBase64,
                              name: store.userName,
                              size: 72),
                          Positioned(
                            right: -6,
                            bottom: -6,
                            child: PressScale(
                              onTap: _editProfilePic,
                              child: Container(
                                key: const ValueKey('profile-pencil'),
                                width: 30,
                                height: 30,
                                decoration: BoxDecoration(
                                  color: ink.lime,
                                  shape: BoxShape.circle,
                                ),
                                child: AppIcon(Icons.edit,
                                    size: 15, color: ink.onLime),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(width: K.s16),
                      Expanded(
                        child: Text(
                          store.userName.isEmpty ? 'Salman' : store.userName,
                          style: theme.textTheme.titleLarge,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: DTSpacing.xl),
                  Text('Name', style: theme.textTheme.labelLarge),
                  const SizedBox(height: DTSpacing.sm),
                  TextField(
                    controller: _name,
                    textCapitalization: TextCapitalization.words,
                    onSubmitted: (v) async {
                      await store.setUserName(v);
                      _snack('Name saved');
                    },
                    decoration: const InputDecoration(hintText: 'Salman'),
                  ),
                  const SizedBox(height: DTSpacing.xl),
                  Text('Monthly budget', style: theme.textTheme.labelLarge),
                  const SizedBox(height: DTSpacing.sm),
                  TextField(
                    controller: _budget,
                    keyboardType: TextInputType.number,
                    onSubmitted: (v) async {
                      await store.setBudget(
                          double.tryParse(v.replaceAll(',', '')) ?? 0);
                      _snack('Budget saved');
                    },
                    decoration: const InputDecoration(
                      prefixText: '৳ ',
                      hintText: 'e.g. 15000 — blank for none',
                    ),
                  ),
                  const SizedBox(height: DTSpacing.xs),
                  Text('Press done on the keyboard to save.',
                      style: theme.textTheme.bodySmall),
                ],
              ),
            ),
            FadeUp(
              index: 1,
              child: _card(
                context,
                children: [
                  Text('Appearance', style: theme.textTheme.titleLarge),
                  const SizedBox(height: DTSpacing.xl),
                  Segmented<ThemeMode>(
                    options: const [
                      (value: ThemeMode.system, label: 'System'),
                      (value: ThemeMode.light, label: 'Light'),
                      (value: ThemeMode.dark, label: 'Dark'),
                    ],
                    selected: store.themeMode,
                    onChanged: (m) => store.setThemeMode(m),
                  ),
                ],
              ),
            ),
            FadeUp(
              index: 2,
              child: _card(
                context,
                children: [
                  Row(
                    children: [
                      AppIcon(Icons.auto_awesome, color: ink.text),
                      const SizedBox(width: K.s8),
                      Text('Khoroch AI', style: theme.textTheme.titleLarge),
                    ],
                  ),
                  const SizedBox(height: DTSpacing.sm),
                  Text(
                    'Type messy Bangla on Home and the AI organises it. '
                    'Works offline without a key; a free Groq key makes it smarter. '
                    'The key stays on this phone only.',
                    style: theme.textTheme.bodyMedium
                        ?.copyWith(color: ink.textMuted),
                  ),
                  const SizedBox(height: DTSpacing.xl),
                  Text('Groq API key', style: theme.textTheme.labelLarge),
                  const SizedBox(height: DTSpacing.sm),
                  TextField(
                    controller: _key,
                    obscureText: true,
                    autocorrect: false,
                    decoration: const InputDecoration(hintText: 'gsk_…'),
                  ),
                  const SizedBox(height: DTSpacing.xs),
                  Text('Get one free at console.groq.com',
                      style: theme.textTheme.bodySmall),
                  const SizedBox(height: DTSpacing.xl),
                  Row(
                    children: [
                      Expanded(
                        child: PressScale(
                          onTap: () async {
                            await store.setGroqKey(_key.text);
                            _snack(store.groqApiKey.isEmpty
                                ? 'Key cleared — offline parser only'
                                : 'Key saved on this phone');
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            decoration: BoxDecoration(
                              color: ink.forest,
                              borderRadius: DTShape.button,
                            ),
                            alignment: Alignment.center,
                            child: Text('Save key',
                                style: theme.textTheme.titleMedium
                                    ?.copyWith(color: ink.onForest)),
                          ),
                        ),
                      ),
                      const SizedBox(width: K.s12),
                      Expanded(
                        child: PressScale(
                          onTap: _testing ? null : _testKey,
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            decoration: BoxDecoration(
                              color: ink.lime,
                              borderRadius: DTShape.button,
                            ),
                            alignment: Alignment.center,
                            child: _testing
                                ? const ThinkingDots()
                                : Text('Test key',
                                    style: theme.textTheme.titleMedium
                                        ?.copyWith(color: ink.onLime)),
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (_testResult != null) ...[
                    const SizedBox(height: DTSpacing.md),
                    Row(
                      children: [
                        AppIcon(
                          _testOk
                              ? Icons.check_circle_outline
                              : Icons.error_outline,
                          size: 19,
                          color: _testOk ? ink.success : ink.danger,
                        ),
                        const SizedBox(width: K.s8),
                        Expanded(
                          child: Text(_testResult!,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: _testOk ? ink.success : ink.danger,
                              )),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            FadeUp(
              index: 4,
              child: _card(
                context,
                children: [
                  Row(
                    children: [
                      AppIcon(Icons.lock_outline, color: ink.text),
                      const SizedBox(width: K.s8),
                      Text('App lock', style: theme.textTheme.titleLarge),
                      const SizedBox(width: DTSpacing.sm),
                      NewBadge('settings-lock'),
                    ],
                  ),
                  const SizedBox(height: DTSpacing.sm),
                  Text(
                    store.pinSet
                        ? 'PIN is on. It locks when you open the app, '
                            'and again after the app stays in the '
                            'background for the time below. While you '
                            'are using the app, it stays unlocked.'
                        : 'Set a 4-digit PIN. It will lock when you '
                            'open the app, and again after the app '
                            'stays in the background for the time below.',
                    style: theme.textTheme.bodyMedium
                        ?.copyWith(color: ink.textMuted),
                  ),
                  const SizedBox(height: DTSpacing.xl),
                  Text('Lock again after background',
                      style: theme.textTheme.labelLarge),
                  const SizedBox(height: DTSpacing.sm),
                  Segmented<int>(
                    options: const [
                      (value: 0, label: 'Immediately'),
                      (value: 1, label: '1 minute'),
                      (value: 5, label: '5 minutes'),
                    ],
                    selected: store.lockTimeoutMinutes,
                    onChanged: (m) => store.setLockTimeoutMinutes(m),
                  ),
                  const SizedBox(height: DTSpacing.xl),
                  _rowButton(
                    context,
                    Icons.pin_outlined,
                    store.pinSet ? 'Change PIN' : 'Set PIN',
                    () => _pinDialog(context),
                  ),
                  if (store.pinSet) ...[
                    const SizedBox(height: DTSpacing.md),
                    _rowButton(
                      context,
                      Icons.help_outline,
                      store.hasSecurityQuestion
                          ? 'Change security question'
                          : 'Set security question',
                      _changeSecurityQuestion,
                    ),
                    const SizedBox(height: DTSpacing.md),
                    _rowButton(
                      context,
                      Icons.lock_open_outlined,
                      'Remove PIN',
                      _removePin,
                    ),
                  ],
                ],
              ),
            ),
            FadeUp(
              index: 5,
              child: _card(
                context,
                children: [
                  Text('Your data', style: theme.textTheme.titleLarge),
                  const SizedBox(height: DTSpacing.sm),
                  Text(
                    '${store.expenses.length} expenses · ${store.debts.length} debts. '
                    'Everything lives on this phone.',
                    style: theme.textTheme.bodyMedium
                        ?.copyWith(color: ink.textMuted),
                  ),
                  const SizedBox(height: DTSpacing.xl),
                  _rowButton(
                    context,
                    Icons.ios_share_outlined,
                    'Copy CSV export',
                    () async {
                      await Clipboard.setData(
                          ClipboardData(text: store.exportCsv()));
                      _snack('CSV copied — paste it anywhere');
                    },
                  ),
                  const SizedBox(height: DTSpacing.md),
                  _rowButton(
                    context,
                    Icons.replay_outlined,
                    'Replay the intro',
                    () async {
                      await store.replayOnboarding();
                      _snack('Intro will show on next open');
                    },
                  ),
                ],
              ),
            ),
            // Credit card (Salman v10.2.2): elegant, unique —
            // no generic tagline, no plain "made by" line.
            FadeUp(
              index: 6,
              child: Container(
                key: const ValueKey('credit-card'),
                margin: const EdgeInsets.fromLTRB(K.margin, K.s24, K.margin, 0),
                padding: const EdgeInsets.all(K.s24),
                decoration: BoxDecoration(
                  color: ink.forest,
                  borderRadius:
                      BorderRadius.circular(DTRadius.xl + DTSpacing.xs),
                  boxShadow: DTElevation.hero,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: ink.lime,
                            borderRadius: DTShape.squircle(44),
                          ),
                          child: AiMark(size: 27, color: ink.onLime),
                        ),
                        const SizedBox(width: K.s12),
                        Text('KHOROCH',
                            style: theme.textTheme.headlineSmall
                                ?.copyWith(color: ink.onForest)),
                        const SizedBox(width: DTSpacing.sm),
                        DiamondDot(size: 6, color: ink.lime),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: ink.onForest.withValues(alpha: 0.12),
                            borderRadius: DTShape.badge,
                          ),
                          child: Text('v10.2.2',
                              style: theme.textTheme.labelLarge
                                  ?.copyWith(color: ink.lime)),
                        ),
                      ],
                    ),
                    const SizedBox(height: K.s32),
                    Text('Dreamed, designed & built by',
                        style: theme.textTheme.bodyMedium?.copyWith(
                            color: ink.onForestMuted,
                            fontStyle: FontStyle.italic)),
                    const SizedBox(height: DTSpacing.xs),
                    Text('Naimur Rahman',
                        style: theme.textTheme.headlineLarge
                            ?.copyWith(color: ink.onForest)),
                    const SizedBox(height: K.s16),
                    Row(
                      children: [
                        Container(
                          height: 4,
                          width: 64,
                          decoration: BoxDecoration(
                            color: ink.lime,
                            borderRadius: DTShape.badge,
                          ),
                        ),
                        const SizedBox(width: 10),
                        DiamondDot(size: 7, color: ink.lime),
                        const SizedBox(width: 10),
                        Container(
                          height: 4,
                          width: 18,
                          decoration: BoxDecoration(
                            color: ink.onForest.withValues(alpha: 0.35),
                            borderRadius: DTShape.badge,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: K.s16),
                    Text('Where every taka finds its place.',
                        style: theme.textTheme.bodyMedium
                            ?.copyWith(color: ink.onForestMuted)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _card(BuildContext context, {required List<Widget> children}) {
    final ink = InkTone.of(context);
    return Container(
      margin: const EdgeInsets.fromLTRB(K.margin, K.s16, K.margin, 0),
      padding: const EdgeInsets.all(K.s20),
      decoration: BoxDecoration(
        color: ink.surface,
        borderRadius: BorderRadius.circular(DTRadius.xl),
        boxShadow: DTElevation.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: children,
      ),
    );
  }

  Widget _rowButton(
    BuildContext context,
    IconData icon,
    String label,
    VoidCallback onTap,
  ) {
    final ink = InkTone.of(context);
    final theme = Theme.of(context);
    return PressScale(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(K.s16),
        decoration: BoxDecoration(
          color: ink.surface2,
          borderRadius: BorderRadius.circular(DTRadius.lg),
        ),
        child: Row(
          children: [
            AppIcon(icon, color: ink.text),
            const SizedBox(width: K.s12),
            Expanded(child: Text(label, style: theme.textTheme.titleMedium)),
            AppIcon(Icons.chevron_right, color: ink.textMuted),
          ],
        ),
      ),
    );
  }
}
