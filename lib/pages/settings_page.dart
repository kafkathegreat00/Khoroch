// ignore_for_file: type=lint, deprecated_member_use
import 'package:flutter/material.dart';
import '../services/l10n.dart';
import 'dart:convert';

import 'package:flutter/services.dart';

import '../services/groq.dart';
import 'privacy_page.dart';
import 'terms_page.dart';
import '../services/store.dart';
import '../theme/tokens.dart';
import '../widgets/app_icons.dart';
import '../widgets/credit_photo.dart';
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

  void _snack(String message) => showBakshoToast(context, message);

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
          title: Text(store.pinSet ? 'Change PIN'.tr : 'Set PIN'.tr),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (store.pinSet) ...[
                  Text('Current PIN'.tr,
                      style: Theme.of(context).textTheme.labelLarge),
                  const SizedBox(height: DTSpacing.sm),
                  TextField(
                    controller: current,
                    keyboardType: TextInputType.number,
                    obscureText: true,
                    maxLength: 4,
                    autofocus: true,
                    decoration: InputDecoration(hintText: '••••'),
                  ),
                  const SizedBox(height: DTSpacing.xl),
                ],
                Text('New 4-digit PIN'.tr,
                    style: Theme.of(context).textTheme.labelLarge),
                const SizedBox(height: DTSpacing.sm),
                TextField(
                  controller: pin,
                  keyboardType: TextInputType.number,
                  obscureText: true,
                  maxLength: 4,
                  autofocus: !store.pinSet,
                  decoration: InputDecoration(hintText: '••••'),
                ),
                const SizedBox(height: DTSpacing.xl),
                Text('Confirm PIN'.tr,
                    style: Theme.of(context).textTheme.labelLarge),
                const SizedBox(height: DTSpacing.sm),
                TextField(
                  controller: confirm,
                  keyboardType: TextInputType.number,
                  obscureText: true,
                  maxLength: 4,
                  decoration: InputDecoration(hintText: '••••'),
                ),
                if (needQuestion) ...[
                  const SizedBox(height: DTSpacing.xl),
                  Text('Security question (for forgot PIN)'.tr,
                      style: Theme.of(context).textTheme.labelLarge),
                  const SizedBox(height: DTSpacing.sm),
                  TextField(
                    controller: question,
                    decoration:
                        InputDecoration(hintText: 'e.g. My first school name?'),
                  ),
                  const SizedBox(height: DTSpacing.xl),
                  Text('Answer'.tr,
                      style: Theme.of(context).textTheme.labelLarge),
                  const SizedBox(height: DTSpacing.sm),
                  TextField(
                    controller: answer,
                    decoration: InputDecoration(
                        hintText: 'Only you should know this'.tr),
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
              child: Text('Cancel'.tr, style: TextStyle(color: ink.textMuted)),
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
              child: Text('Save PIN'.tr),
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
    _snack('PIN saved — it locks when you open the app.'.tr);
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
              Text('Enter your current PIN to continue.'.tr,
                  style: Theme.of(context).textTheme.bodyMedium),
              const SizedBox(height: DTSpacing.md),
              TextField(
                controller: current,
                keyboardType: TextInputType.number,
                obscureText: true,
                maxLength: 4,
                autofocus: true,
                decoration: InputDecoration(hintText: '••••'),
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
              child: Text('Cancel'.tr, style: TextStyle(color: ink.textMuted)),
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
                  setLocal(() => error = 'Wrong PIN.'.tr);
                }
              },
              child: Text('Continue'.tr),
            ),
          ],
        ),
      ),
    );
    return ok == true;
  }

  Future<void> _removePin() async {
    if (!await _confirmCurrentPin('Remove PIN'.tr)) return;
    await store.removePin();
    _snack('PIN removed — the app will not lock.'.tr);
  }

  Future<void> _changeSecurityQuestion() async {
    if (!await _confirmCurrentPin('Security question'.tr)) return;
    if (!mounted) return;
    final question = TextEditingController(text: store.securityQuestion);
    final answer = TextEditingController();
    final ink = InkTone.of(context);
    String? error;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setLocal) => AlertDialog(
          title: Text('Security question'.tr),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Used on the lock screen if you forget your PIN.'.tr,
                  style: Theme.of(context).textTheme.bodyMedium),
              const SizedBox(height: DTSpacing.md),
              Text('Question'.tr,
                  style: Theme.of(context).textTheme.labelLarge),
              const SizedBox(height: DTSpacing.sm),
              TextField(
                controller: question,
                autofocus: true,
                decoration:
                    InputDecoration(hintText: 'e.g. My first school name?'),
              ),
              const SizedBox(height: DTSpacing.xl),
              Text('Answer'.tr, style: Theme.of(context).textTheme.labelLarge),
              const SizedBox(height: DTSpacing.sm),
              TextField(
                controller: answer,
                decoration:
                    InputDecoration(hintText: 'Only you should know this'.tr),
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
              child: Text('Cancel'.tr, style: TextStyle(color: ink.textMuted)),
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
                  setLocal(
                      () => error = 'Add a security question and answer.'.tr);
                } else {
                  Navigator.of(context).pop(true);
                }
              },
              child: Text('Save'.tr),
            ),
          ],
        ),
      ),
    );
    if (ok == true) {
      await store.setSecurityQuestion(question.text, answer.text);
      _snack('Security question saved.'.tr);
    }
  }

  /// Restore (v10.3.6): paste a backup, see what is inside,
  /// confirm, then replace — with Undo on the toast. A wrong
  /// paste is rejected before anything changes.
  Future<void> _restoreBackup() async {
    final controller = TextEditingController();
    String? error;
    final raw = await showDialog<String>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setLocal) => AlertDialog(
          title: Text('Restore backup'.tr),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Paste a Baksho backup. It replaces the entries on this phone. Your PIN stays as it is.'
                    .tr,
              ),
              const SizedBox(height: DTSpacing.md),
              TextField(
                key: const ValueKey('restore-backup-field'),
                controller: controller,
                maxLines: 5,
                decoration: InputDecoration(
                  hintText: 'Paste backup here'.tr,
                  errorText: error,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text('Cancel'.tr),
            ),
            TextButton(
              key: const ValueKey('restore-backup-check'),
              onPressed: () {
                try {
                  store.previewBackup(controller.text);
                  Navigator.of(context).pop(controller.text);
                } on FormatException {
                  setLocal(() =>
                      error = 'This is not a Baksho backup.'.tr);
                }
              },
              child: Text('Check backup'.tr),
            ),
          ],
        ),
      ),
    );
    if (raw == null || !mounted) return;
    final preview = store.previewBackup(raw);
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Replace everything?'.tr),
        content: Text(
          'Backup has ${preview.expenses} entries and ${preview.debts} debts. '
          'This phone has ${store.expenses.length} entries and ${store.debts.length} debts. '
          'Restoring replaces them.'
              .tr,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text('Cancel'.tr),
          ),
          TextButton(
            key: const ValueKey('restore-backup-confirm'),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text('Restore'.tr),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final previous = await store.restoreBackup(raw);
    if (!mounted) return;
    showBakshoToast(
      context,
      'Backup restored.'.tr,
      onUndo: () => store.restoreBackup(previous),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ink = InkTone.of(context);
    final theme = Theme.of(context);
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) => Scaffold(
        appBar: AppBar(title: Text('Settings'.tr)),
        body: ListView(
          padding: const EdgeInsets.only(bottom: DTSpacing.floatingClearance),
          children: [
            FadeUp(
              child: _card(
                context,
                children: [
                  Text('You'.tr, style: theme.textTheme.titleLarge),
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
                              size: 72,
                              scale: store.profilePicScale,
                              dx: store.profilePicDx,
                              dy: store.profilePicDy),
                          Positioned(
                            right: -6,
                            bottom: -6,
                            child: PressScale(
                              onTap: () =>
                                  showProfilePicCustomizer(context, store),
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
                  Text('Name'.tr, style: theme.textTheme.labelLarge),
                  const SizedBox(height: DTSpacing.sm),
                  TextField(
                    controller: _name,
                    textCapitalization: TextCapitalization.words,
                    onSubmitted: (v) async {
                      await store.setUserName(v);
                      _snack('Name saved'.tr);
                    },
                    decoration: InputDecoration(hintText: 'Salman'),
                  ),
                  const SizedBox(height: DTSpacing.xl),
                  Text('Monthly budget'.tr, style: theme.textTheme.labelLarge),
                  const SizedBox(height: DTSpacing.sm),
                  TextField(
                    controller: _budget,
                    keyboardType: TextInputType.number,
                    onSubmitted: (v) async {
                      await store.setBudget(
                          double.tryParse(v.replaceAll(',', '')) ?? 0);
                      _snack('Budget saved'.tr);
                    },
                    decoration: InputDecoration(
                      prefixText: '৳ ',
                      hintText: 'e.g. 15000 — blank for none',
                    ),
                  ),
                  const SizedBox(height: DTSpacing.xs),
                  Text('Press done on the keyboard to save.'.tr,
                      style: theme.textTheme.bodySmall),
                ],
              ),
            ),
            FadeUp(
              index: 1,
              child: _card(
                context,
                children: [
                  Text('Appearance'.tr, style: theme.textTheme.titleLarge),
                  const SizedBox(height: DTSpacing.xl),
                  Segmented<ThemeMode>(
                    options: [
                      (value: ThemeMode.system, label: 'System'.tr),
                      (value: ThemeMode.light, label: 'Light'.tr),
                      (value: ThemeMode.dark, label: 'Dark'.tr),
                    ],
                    selected: store.themeMode,
                    onChanged: (m) => store.setThemeMode(m),
                  ),
                  const SizedBox(height: DTSpacing.xl),
                  Text('Language'.tr, style: theme.textTheme.titleLarge),
                  const SizedBox(height: DTSpacing.xl),
                  Segmented<AppLanguage>(
                    key: const ValueKey('language-toggle'),
                    options: [
                      (value: AppLanguage.english, label: 'English'.tr),
                      (value: AppLanguage.bangla, label: 'Bangla'.tr),
                    ],
                    selected: store.language,
                    onChanged: (l) => store.setLanguage(l),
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
                      Text('Baksho AI'.tr, style: theme.textTheme.titleLarge),
                    ],
                  ),
                  const SizedBox(height: DTSpacing.sm),
                  Text(
                    'Type messy Bangla on Home and the AI organises it. Works offline without a key; a free Groq key makes it smarter. The key stays on this phone only.'
                        .tr,
                    style: theme.textTheme.bodyMedium
                        ?.copyWith(color: ink.textMuted),
                  ),
                  const SizedBox(height: DTSpacing.xl),
                  Text('Groq API key'.tr, style: theme.textTheme.labelLarge),
                  const SizedBox(height: DTSpacing.sm),
                  TextField(
                    controller: _key,
                    obscureText: true,
                    autocorrect: false,
                    decoration: InputDecoration(hintText: 'gsk_…'),
                  ),
                  const SizedBox(height: DTSpacing.xs),
                  Text('Get one free at console.groq.com'.tr,
                      style: theme.textTheme.bodySmall),
                  const SizedBox(height: DTSpacing.xl),
                  Row(
                    children: [
                      Expanded(
                        child: PressScale(
                          onTap: () async {
                            await store.setGroqKey(_key.text);
                            _snack(store.groqApiKey.isEmpty
                                ? 'Key cleared — offline parser only'.tr
                                : 'Key saved on this phone'.tr);
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            decoration: BoxDecoration(
                              color: ink.forest,
                              borderRadius: DTShape.button,
                            ),
                            alignment: Alignment.center,
                            child: Text('Save key'.tr,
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
                                : Text('Test key'.tr,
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
                      Text('App lock'.tr, style: theme.textTheme.titleLarge),
                      const SizedBox(width: DTSpacing.sm),
                      NewBadge('settings-lock'),
                    ],
                  ),
                  const SizedBox(height: DTSpacing.sm),
                  Text(
                    store.pinSet
                        ? 'PIN is on. It locks when you open the app, and again after the app stays in the background for the time below. While you are using the app, it stays unlocked.'
                            .tr
                        : 'Set a 4-digit PIN. It will lock when you open the app, and again after the app stays in the background for the time below.'
                            .tr,
                    style: theme.textTheme.bodyMedium
                        ?.copyWith(color: ink.textMuted),
                  ),
                  const SizedBox(height: DTSpacing.xl),
                  Text('Lock again after background'.tr,
                      style: theme.textTheme.labelLarge),
                  const SizedBox(height: DTSpacing.sm),
                  Segmented<int>(
                    options: [
                      (value: 0, label: 'Immediately'.tr),
                      (value: 1, label: '1 minute'.tr),
                      (value: 5, label: '5 minutes'.tr),
                    ],
                    selected: store.lockTimeoutMinutes,
                    onChanged: (m) => store.setLockTimeoutMinutes(m),
                  ),
                  const SizedBox(height: DTSpacing.xl),
                  _rowButton(
                    context,
                    Icons.pin_outlined,
                    store.pinSet ? 'Change PIN'.tr : 'Set PIN'.tr,
                    () => _pinDialog(context),
                  ),
                  if (store.pinSet) ...[
                    const SizedBox(height: DTSpacing.md),
                    _rowButton(
                      context,
                      Icons.help_outline,
                      store.hasSecurityQuestion
                          ? 'Change security question'.tr
                          : 'Set security question'.tr,
                      _changeSecurityQuestion,
                    ),
                    const SizedBox(height: DTSpacing.md),
                    _rowButton(
                      context,
                      Icons.lock_open_outlined,
                      'Remove PIN'.tr,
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
                  Text('Your data'.tr, style: theme.textTheme.titleLarge),
                  const SizedBox(height: DTSpacing.sm),
                  Text(
                    '${store.expenses.length} expenses · ${store.debts.length} debts. Everything lives on this phone.'
                        .tr,
                    style: theme.textTheme.bodyMedium
                        ?.copyWith(color: ink.textMuted),
                  ),
                  const SizedBox(height: DTSpacing.xl),
                  _rowButton(
                    context,
                    Icons.ios_share_outlined,
                    'Copy CSV export'.tr,
                    () async {
                      await Clipboard.setData(
                          ClipboardData(text: store.exportCsv()));
                      _snack('CSV copied — paste it anywhere'.tr);
                    },
                  ),
                  const SizedBox(height: DTSpacing.md),
                  _rowButton(
                    context,
                    Icons.backup_outlined,
                    'Copy full backup'.tr,
                    () async {
                      await Clipboard.setData(
                          ClipboardData(text: store.exportBackup()));
                      _snack(
                          'Backup copied — keep it somewhere safe'.tr);
                    },
                  ),
                  const SizedBox(height: DTSpacing.md),
                  _rowButton(
                    context,
                    Icons.restore_outlined,
                    'Restore backup'.tr,
                    _restoreBackup,
                  ),
                  const SizedBox(height: DTSpacing.md),
                  _rowButton(
                    context,
                    Icons.privacy_tip_outlined,
                    'Privacy Policy'.tr,
                    () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const PrivacyPage())),
                  ),
                  const SizedBox(height: DTSpacing.md),
                  _rowButton(
                    context,
                    Icons.description_outlined,
                    'Terms & Conditions'.tr,
                    () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const TermsPage())),
                  ),
                  const SizedBox(height: DTSpacing.md),
                  _rowButton(
                    context,
                    Icons.replay_outlined,
                    'Replay the intro'.tr,
                    () async {
                      await store.replayOnboarding();
                      _snack('Intro will show on next open'.tr);
                    },
                  ),
                ],
              ),
            ),
            // Credit (v10.3.3, Salman): "Created by" ABOVE the
            // card; inside the card ONLY his photo and his name,
            // the name block exactly as tall as the photo. No
            // app name, no icon, no version, no bottom text.
            FadeUp(
              index: 6,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                        K.margin, K.s24, K.margin, K.s8),
                    child: Text('Created by'.tr,
                        style: theme.textTheme.titleMedium
                            ?.copyWith(color: ink.textMuted)),
                  ),
                  PressScale(
                    key: const ValueKey('credit-card'),
                    onTap: () => openExternalUrl(context, creatorFacebookUrl),
                    child: Container(
                      margin:
                          const EdgeInsets.fromLTRB(K.margin, 0, K.margin, 0),
                      padding: const EdgeInsets.all(K.s20),
                      decoration: BoxDecoration(
                        color: ink.forest,
                        borderRadius:
                            BorderRadius.circular(DTRadius.xl + DTSpacing.xs),
                        boxShadow: DTElevation.hero,
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          ClipRRect(
                            key: const ValueKey('credit-photo'),
                            borderRadius: BorderRadius.circular(DTRadius.lg),
                            child: Image.memory(
                              base64Decode(creditPhotoBase64),
                              width: 92,
                              height: 92,
                              fit: BoxFit.cover,
                            ),
                          ),
                          const SizedBox(width: K.s16),
                          Expanded(
                            child: SizedBox(
                              key: const ValueKey('credit-name'),
                              height: 92,
                              child: FittedBox(
                                // Name fills the photo's height —
                                // two stacked lines, nothing else.
                                fit: BoxFit.fill,
                                alignment: Alignment.centerLeft,
                                child: Text('Naimur\nRahman',
                                    style: DTTypography.display(ink.onForest,
                                        size: 44)),
                              ),
                            ),
                          ),
                        ],
                      ),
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
