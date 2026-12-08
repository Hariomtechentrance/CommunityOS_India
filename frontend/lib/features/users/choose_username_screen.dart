import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/api_client.dart';
import '../../core/session/session_controller.dart';
import '../../core/widgets/max_width_box.dart';
import 'user_repository.dart';
import 'package:frontend/l10n/l10n.dart';

/// Lets people pick their own @username (like "hariom_003" or
/// "rahul.vlogs"), checking availability live as they type. Rules and
/// limits are enforced by the server (backend/src/users/username.ts); the
/// quick checks here only save a round trip for obviously invalid input.
class ChooseUsernameScreen extends ConsumerStatefulWidget {
  const ChooseUsernameScreen({super.key});

  @override
  ConsumerState<ChooseUsernameScreen> createState() => _ChooseUsernameScreenState();
}

class _ChooseUsernameScreenState extends ConsumerState<ChooseUsernameScreen> {
  final _controller = TextEditingController();
  Timer? _debounce;
  int _requestSeq = 0;

  bool _checking = false;
  bool _saving = false;
  UsernameCheck? _check;
  String? _error;

  String? get _current => ref.read(sessionControllerProvider).value?.user?.username;

  @override
  void initState() {
    super.initState();
    _controller.text = _current ?? '';
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  /// Same rules as the server, minus "reserved" and "taken", which only it knows.
  String? _localProblem(String u) {
    if (u.length < 3) return 'too_short';
    if (u.length > 30) return 'too_long';
    if (!RegExp(r'^[a-z0-9._]+$').hasMatch(u)) return 'invalid_chars';
    if (!RegExp(r'[a-z]').hasMatch(u)) return 'needs_letter';
    if (u.startsWith('.') || u.endsWith('.') || u.contains('..')) return 'bad_dots';
    return null;
  }

  void _onChanged(String value) {
    _debounce?.cancel();
    final username = value.trim();
    setState(() {
      _error = null;
      _check = null;
      _checking = false;
    });
    if (username.isEmpty || username == _current) return;
    final problem = _localProblem(username);
    if (problem != null) {
      setState(() => _check = UsernameCheck(username: username, available: false, reason: problem));
      return;
    }
    setState(() => _checking = true);
    _debounce = Timer(const Duration(milliseconds: 400), () => _runCheck(username));
  }

  Future<void> _runCheck(String username) async {
    final seq = ++_requestSeq;
    try {
      final check = await ref.read(userRepositoryProvider).checkUsername(username);
      if (!mounted || seq != _requestSeq) return; // a newer check is on its way
      setState(() {
        _check = check;
        _checking = false;
      });
    } catch (e) {
      if (!mounted || seq != _requestSeq) return;
      setState(() {
        _checking = false;
        _error = apiErrorMessage(e);
      });
    }
  }

  void _useSuggestion(String suggestion) {
    _controller.value = TextEditingValue(
      text: suggestion,
      selection: TextSelection.collapsed(offset: suggestion.length),
    );
    _onChanged(suggestion);
  }

  Future<void> _save() async {
    final username = _controller.text.trim();
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final user = await ref.read(userRepositoryProvider).changeUsername(username);
      await ref.read(sessionControllerProvider.notifier).applyUser(user);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.usernameSaved(user.username ?? username))),
      );
      Navigator.of(context).pop(true);
    } on DioException catch (e) {
      if (!mounted) return;
      final data = e.response?.data;
      final code = data is Map ? data['code'] as String? : null;
      setState(() {
        if (code == 'username_cooldown') {
          _error = context.l10n.usernameCooldown(_formatDate(data['nextAllowedAt'] as String?));
        } else if (code != null && code.startsWith('username_')) {
          _check = UsernameCheck(
            username: username,
            available: false,
            reason: code.substring('username_'.length),
            suggestions: (data['suggestions'] as List?)?.cast<String>() ?? const [],
          );
        } else {
          _error = apiErrorMessage(e);
        }
      });
    } catch (e) {
      if (mounted) setState(() => _error = apiErrorMessage(e));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  String _formatDate(String? iso) {
    final date = iso == null ? null : DateTime.tryParse(iso)?.toLocal();
    if (date == null) return '';
    try {
      return DateFormat.yMMMd(Localizations.localeOf(context).toString()).format(date);
    } catch (_) {
      return DateFormat.yMMMd('en').format(date); // no date names for this language
    }
  }

  String _reasonText(BuildContext context, UsernameCheck check) {
    final l10n = context.l10n;
    switch (check.reason) {
      case 'too_short':
        return l10n.usernameTooShort;
      case 'too_long':
        return l10n.usernameTooLong;
      case 'invalid_chars':
        return l10n.usernameInvalidChars;
      case 'needs_letter':
        return l10n.usernameNeedsLetter;
      case 'bad_dots':
        return l10n.usernameBadDots;
      case 'reserved':
        return l10n.usernameReserved;
      default:
        return l10n.usernameTaken(check.username);
    }
  }

  Widget _status(BuildContext context) {
    final username = _controller.text.trim();
    if (_checking) {
      return Row(
        children: [
          const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2)),
          const SizedBox(width: 8),
          Text(context.l10n.usernameChecking),
        ],
      );
    }
    if (username.isNotEmpty && username == _current) {
      return Text(context.l10n.usernameIsYours, style: const TextStyle(color: Colors.black54));
    }
    final check = _check;
    if (check == null) return const SizedBox.shrink();
    final ok = check.available;
    final color = ok ? Colors.green.shade700 : Theme.of(context).colorScheme.error;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(ok ? Icons.check_circle : Icons.error_outline, size: 18, color: color),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            ok ? context.l10n.usernameAvailable(check.username) : _reasonText(context, check),
            style: TextStyle(color: color),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final chosenBefore = ref.watch(sessionControllerProvider).value?.user?.hasChosenUsername ?? false;
    final username = _controller.text.trim();
    final canSave = !_saving &&
        !_checking &&
        username.isNotEmpty &&
        username != _current &&
        (_check?.available ?? false);
    final suggestions = _check?.suggestions ?? const <String>[];

    return Scaffold(
      appBar: AppBar(
        title: Text(chosenBefore ? context.l10n.changeUsername : context.l10n.chooseYourUsername),
      ),
      body: MaxWidthBox(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(context.l10n.usernameIntro),
            const SizedBox(height: 20),
            TextField(
              controller: _controller,
              autofocus: true,
              autocorrect: false,
              enableSuggestions: false,
              keyboardType: TextInputType.visiblePassword, // no autocorrect/capitals
              textInputAction: TextInputAction.done,
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z0-9._]')),
                _LowerCaseFormatter(),
                LengthLimitingTextInputFormatter(30),
              ],
              decoration: InputDecoration(
                labelText: context.l10n.usernameLabel,
                prefixText: '@',
                border: const OutlineInputBorder(),
              ),
              onChanged: _onChanged,
              onSubmitted: (_) => canSave ? _save() : null,
            ),
            const SizedBox(height: 10),
            _status(context),
            if (suggestions.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(context.l10n.usernameTryThese, style: Theme.of(context).textTheme.labelLarge),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  for (final s in suggestions)
                    ActionChip(label: Text('@$s'), onPressed: () => _useSuggestion(s)),
                ],
              ),
            ],
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
            ],
            const SizedBox(height: 16),
            Text(
              context.l10n.usernameRules,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Colors.black54),
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: canSave ? _save : null,
              child: _saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : Text(context.l10n.actionSave),
            ),
          ],
        ),
      ),
    );
  }
}

class _LowerCaseFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) =>
      newValue.copyWith(text: newValue.text.toLowerCase());
}
