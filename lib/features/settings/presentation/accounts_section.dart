import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lume/core/errors.dart';
import 'package:lume/core/theme/lume_icons.dart';
import 'package:lume/core/theme/palette.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/core/widgets/focus_ring.dart';
import 'package:lume/data/api/opensubtitles_client.dart';
import 'package:lume/data/secure_store.dart';
import 'package:lume/features/settings/application/opensubtitles_account.dart';
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Widest a text field in the account card grows.
const _fieldWidth = 320.0;

/// Text for a failed sign-in.
String signInErrorText(AppLocalizations l10n, LumeError error) {
  if (error.cause is KeychainUnavailable) return l10n.osKeychainMissing;
  return switch (error.code) {
    LumeErrorCode.unauthorized => l10n.osWrongPassword,
    LumeErrorCode.missingApiKey => l10n.osNeedsKeyToSignIn,
    LumeErrorCode.network => l10n.onlineOffline,
    LumeErrorCode.rateLimited => l10n.onlineBusy,
    _ => l10n.osSignInFailed,
  };
}

/// Text for a key that couldn't be saved.
String keyErrorText(AppLocalizations l10n, LumeError error) {
  if (error.cause is KeychainUnavailable) return l10n.osKeychainMissing;
  return l10n.osKeyInvalid;
}

/// Settings → Accounts → OpenSubtitles (docs/07): sign in or out, the
/// username, downloads left today and, under Advanced, the user's own API
/// key.
class OpenSubtitlesAccountCard extends ConsumerStatefulWidget {
  const OpenSubtitlesAccountCard({super.key});

  @override
  ConsumerState<OpenSubtitlesAccountCard> createState() => _CardState();
}

class _CardState extends ConsumerState<OpenSubtitlesAccountCard> {
  final _username = TextEditingController();
  final _password = TextEditingController();
  final _key = TextEditingController();
  bool _signingIn = false;
  bool _savingKey = false;
  bool _showPassword = false;
  bool _showKey = false;
  bool? _advancedOpen;
  bool _prefilled = false;
  String? _signInError;
  String? _keyError;

  @override
  void dispose() {
    _username.dispose();
    _password.dispose();
    _key.dispose();
    super.dispose();
  }

  OsAccountController get _controller =>
      ref.read(osAccountControllerProvider.notifier);

  Future<void> _signIn() async {
    final l10n = AppLocalizations.of(context);
    if (_username.text.trim().isEmpty || _password.text.isEmpty) {
      setState(() => _signInError = l10n.osFillBoth);
      return;
    }
    setState(() {
      _signingIn = true;
      _signInError = null;
    });
    final error = await _controller.signIn(_username.text, _password.text);
    if (!mounted) return;
    setState(() {
      _signingIn = false;
      _signInError = error == null ? null : signInErrorText(l10n, error);
      if (error == null) _password.clear();
    });
  }

  Future<void> _saveKey() async {
    final l10n = AppLocalizations.of(context);
    setState(() {
      _savingKey = true;
      _keyError = null;
    });
    final error = await _controller.saveKey(_key.text);
    if (!mounted) return;
    setState(() {
      _savingKey = false;
      _keyError = error == null ? null : keyErrorText(l10n, error);
      if (error == null) {
        _key.clear();
        // "Add an API key first" no longer holds.
        _signInError = null;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final account = ref.watch(osAccountControllerProvider);
    final state = account.value;
    if (state != null && !_prefilled) {
      _prefilled = true;
      if (!state.signedIn && state.username != null) {
        _username.text = state.username!;
      }
      // Open Advanced at first when there's no key, and leave it open
      // after one is saved.
      _advancedOpen ??= state.keySource == OsKeySource.none;
    }
    final advancedOpen = _advancedOpen ?? false;
    final noKey = state?.keySource == OsKeySource.none;
    final keySection = state == null
        ? null
        : _KeySection(
            state: state,
            field: _key,
            busy: _savingKey,
            error: _keyError,
            showKey: _showKey,
            primary: noKey,
            onToggleKey: () => setState(() => _showKey = !_showKey),
            onSave: _saveKey,
            onRemove: () {
              setState(() => _keyError = null);
              _controller.removeKey();
            },
          );
    // Flat, like every other Settings page (UX-11). With no key nothing
    // online works, so the key comes first, with its note, and is the one
    // filled button; otherwise it waits under Advanced.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (noKey && keySection != null) ...[
          const _KeyMissingNote(),
          const SizedBox(height: LumeSpacing.lg),
          keySection,
          const SizedBox(height: LumeSpacing.lg),
          Divider(height: 1, color: context.lume.divider),
          const SizedBox(height: LumeSpacing.lg),
        ],
        _Header(vip: (state?.signedIn ?? false) && (state?.info?.vip ?? false)),
        const SizedBox(height: LumeSpacing.md),
        if (state == null)
          const _Spinner()
        else if (state.signedIn)
          _SignedIn(
            state: state,
            onRetry: _controller.refresh,
            onSignOut: _controller.signOut,
          )
        else
          _SignInForm(
            expired: state.expired,
            username: _username,
            password: _password,
            busy: _signingIn,
            error: _signInError,
            showPassword: _showPassword,
            primary: !noKey,
            onTogglePassword: () =>
                setState(() => _showPassword = !_showPassword),
            onSubmit: _signIn,
          ),
        if (!noKey) ...[
          const SizedBox(height: LumeSpacing.lg),
          Divider(height: 1, color: context.lume.divider),
          _AdvancedHeader(
            open: advancedOpen,
            onTap: () => setState(() => _advancedOpen = !advancedOpen),
          ),
          if (advancedOpen && keySection != null) keySection,
        ],
      ],
    );
  }
}

/// "Online subtitles need an API key" at the top of Accounts when there
/// is none (UX-11); it was under Advanced.
class _KeyMissingNote extends StatelessWidget {
  const _KeyMissingNote();

  @override
  Widget build(BuildContext context) {
    final palette = context.lume;
    return Row(
      key: const ValueKey('os-key-missing'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(LumeIcons.circleAlert, size: 18, color: palette.warning),
        const SizedBox(width: LumeSpacing.sm),
        Expanded(
          child: Text(
            AppLocalizations.of(context).osKeyMissingNote,
            style: LumeType.bodyStrong.copyWith(color: palette.textPrimary),
          ),
        ),
      ],
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.vip});

  final bool vip;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Row(
      children: [
        Icon(
          LumeIcons.captions,
          size: LumeSizes.panelRowIcon + 2,
          color: context.lume.textSecondary,
        ),
        const SizedBox(width: LumeSpacing.sm),
        Text(
          l10n.osAccountTitle,
          style: LumeType.bodyStrong.copyWith(color: context.lume.textPrimary),
        ),
        if (vip) ...[
          const SizedBox(width: LumeSpacing.sm),
          DecoratedBox(
            decoration: BoxDecoration(
              color: context.lume.accentMuted,
              borderRadius: BorderRadius.circular(LumeRadius.sm),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: LumeSpacing.sm,
                vertical: 2,
              ),
              child: Text(
                l10n.osVip,
                style: LumeType.caption.copyWith(
                  color: context.lume.textPrimary,
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _SignedIn extends StatelessWidget {
  const _SignedIn({
    required this.state,
    required this.onRetry,
    required this.onSignOut,
  });

  final OsAccountState state;
  final VoidCallback onRetry;
  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final info = state.info;
    final level = info?.level;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.osSignedInAs(state.username ?? ''),
          style: LumeType.body.copyWith(color: context.lume.textPrimary),
        ),
        if (level != null && level.isNotEmpty) ...[
          const SizedBox(height: 2),
          Text(
            level,
            style: LumeType.body.copyWith(color: context.lume.textSecondary),
          ),
        ],
        const SizedBox(height: LumeSpacing.md),
        if (info != null)
          _Downloads(info: info)
        else if (state.infoError != null)
          Row(
            children: [
              Text(
                state.infoError!.code == LumeErrorCode.network
                    ? l10n.onlineOffline
                    : l10n.osDownloadsFailed,
                style: LumeType.body.copyWith(
                  color: context.lume.textSecondary,
                ),
              ),
              const SizedBox(width: LumeSpacing.sm),
              _QuietButton(label: l10n.onlineRetry, onPressed: onRetry),
            ],
          )
        else
          Text(
            l10n.osCheckingDownloads,
            style: LumeType.body.copyWith(color: context.lume.textSecondary),
          ),
        const SizedBox(height: LumeSpacing.md),
        _QuietButton(
          key: const ValueKey('os-sign-out'),
          label: l10n.osSignOut,
          icon: LumeIcons.logOut,
          onPressed: onSignOut,
        ),
      ],
    );
  }
}

class _Downloads extends StatelessWidget {
  const _Downloads({required this.info});

  final OsUserInfo info;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final allowed = info.allowedDownloads;
    final left = info.remainingDownloads;
    return SizedBox(
      width: _fieldWidth,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.osDownloadsLeft(left, allowed),
            style: LumeType.body.copyWith(color: context.lume.textPrimary),
          ),
          const SizedBox(height: LumeSpacing.sm),
          ClipRRect(
            borderRadius: BorderRadius.circular(LumeRadius.pill),
            child: LinearProgressIndicator(
              value: allowed <= 0 ? 0 : (left / allowed).clamp(0, 1),
              minHeight: 4,
              color: left == 0 ? context.lume.warning : context.lume.accent,
              backgroundColor: context.lume.progressTrack,
            ),
          ),
        ],
      ),
    );
  }
}

class _SignInForm extends StatelessWidget {
  const _SignInForm({
    required this.expired,
    required this.username,
    required this.password,
    required this.busy,
    required this.error,
    required this.showPassword,
    required this.onTogglePassword,
    required this.onSubmit,
    this.primary = true,
  });

  final bool primary;
  final bool expired;
  final TextEditingController username;
  final TextEditingController password;
  final bool busy;
  final String? error;
  final bool showPassword;
  final VoidCallback onTogglePassword;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AutofillGroup(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            expired ? l10n.osExpired : l10n.osSignedOutHint,
            style: LumeType.body.copyWith(
              color: expired
                  ? context.lume.warning
                  : context.lume.textSecondary,
            ),
          ),
          const SizedBox(height: LumeSpacing.md),
          SettingsTextField(
            key: const ValueKey('os-username'),
            controller: username,
            hint: l10n.osUsername,
            icon: LumeIcons.user,
            enabled: !busy,
            autofillHints: const [AutofillHints.username],
            textInputAction: TextInputAction.next,
          ),
          const SizedBox(height: LumeSpacing.sm),
          SettingsTextField(
            key: const ValueKey('os-password'),
            controller: password,
            hint: l10n.osPassword,
            icon: LumeIcons.lock,
            enabled: !busy,
            obscure: !showPassword,
            autofillHints: const [AutofillHints.password],
            onSubmitted: (_) => onSubmit(),
            trailing: _EyeButton(shown: showPassword, onTap: onTogglePassword),
          ),
          if (error != null) ...[
            const SizedBox(height: LumeSpacing.sm),
            _ErrorText(error!),
          ],
          const SizedBox(height: LumeSpacing.md),
          _PrimaryButton(
            key: const ValueKey('os-sign-in'),
            label: l10n.osSignIn,
            busy: busy,
            filled: primary,
            onPressed: onSubmit,
          ),
          const SizedBox(height: LumeSpacing.md),
          Text(
            l10n.osNoAccount,
            style: LumeType.body.copyWith(color: context.lume.textTertiary),
          ),
        ],
      ),
    );
  }
}

class _AdvancedHeader extends StatelessWidget {
  const _AdvancedHeader({required this.open, required this.onTap});

  final bool open;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Semantics(
      button: true,
      expanded: open,
      child: FocusRing(
        borderRadius: BorderRadius.circular(LumeRadius.sm),
        child: InkWell(
          key: const ValueKey('os-advanced'),
          onTap: onTap,
          borderRadius: BorderRadius.circular(LumeRadius.sm),
          child: SizedBox(
            height: LumeSizes.panelRow,
            child: Row(
              children: [
                Text(
                  l10n.osAdvanced,
                  style: LumeType.body.copyWith(
                    color: context.lume.textSecondary,
                  ),
                ),
                const SizedBox(width: LumeSpacing.xs),
                Icon(
                  open ? LumeIcons.chevronUp : LumeIcons.chevronDown,
                  size: LumeSizes.panelRowIcon,
                  color: context.lume.textSecondary,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _KeySection extends StatelessWidget {
  const _KeySection({
    required this.state,
    required this.field,
    required this.busy,
    required this.error,
    required this.showKey,
    required this.onToggleKey,
    required this.onSave,
    required this.onRemove,
    this.primary = false,
  });

  final bool primary;
  final OsAccountState state;
  final TextEditingController field;
  final bool busy;
  final String? error;
  final bool showKey;
  final VoidCallback onToggleKey;
  final VoidCallback onSave;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final status = switch (state.keySource) {
      OsKeySource.own => l10n.osKeyOwn(state.ownKeyEnding ?? ''),
      OsKeySource.builtIn => l10n.osKeyBuiltIn,
      OsKeySource.none => '',
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.osOwnKeyTitle,
          style: LumeType.body.copyWith(color: context.lume.textPrimary),
        ),
        // With no key the note above the key already says so.
        if (state.keySource != OsKeySource.none) ...[
          const SizedBox(height: LumeSpacing.xs),
          Text(
            status,
            key: const ValueKey('os-key-status'),
            style: LumeType.body.copyWith(color: context.lume.textSecondary),
          ),
        ],
        const SizedBox(height: LumeSpacing.md),
        Row(
          children: [
            Flexible(
              child: SettingsTextField(
                key: const ValueKey('os-key'),
                controller: field,
                hint: l10n.osKeyHint,
                icon: LumeIcons.keyRound,
                enabled: !busy,
                obscure: !showKey,
                onSubmitted: (_) => onSave(),
                trailing: _EyeButton(shown: showKey, onTap: onToggleKey),
              ),
            ),
            const SizedBox(width: LumeSpacing.sm),
            _PrimaryButton(
              key: const ValueKey('os-save-key'),
              label: l10n.osSaveKey,
              busy: busy,
              filled: primary,
              onPressed: onSave,
            ),
          ],
        ),
        if (error != null) ...[
          const SizedBox(height: LumeSpacing.sm),
          _ErrorText(error!),
        ],
        const SizedBox(height: LumeSpacing.sm),
        Text(
          l10n.osKeyHelp,
          style: LumeType.body.copyWith(color: context.lume.textTertiary),
        ),
        if (state.keySource == OsKeySource.own) ...[
          const SizedBox(height: LumeSpacing.md),
          _QuietButton(
            key: const ValueKey('os-remove-key'),
            label: l10n.osRemoveKey,
            icon: LumeIcons.trash2,
            onPressed: onRemove,
          ),
        ],
      ],
    );
  }
}

/// A filled text field for Settings, in the panel's input style.
class SettingsTextField extends StatelessWidget {
  const SettingsTextField({
    required this.controller,
    required this.hint,
    required this.icon,
    this.enabled = true,
    this.obscure = false,
    this.autofillHints,
    this.textInputAction,
    this.onSubmitted,
    this.trailing,
    super.key,
  });

  final TextEditingController controller;
  final String hint;
  final IconData icon;
  final bool enabled;
  final bool obscure;
  final Iterable<String>? autofillHints;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onSubmitted;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(maxWidth: _fieldWidth),
    child: TextField(
      controller: controller,
      enabled: enabled,
      obscureText: obscure,
      enableSuggestions: !obscure,
      autocorrect: false,
      autofillHints: autofillHints,
      textInputAction: textInputAction,
      onSubmitted: onSubmitted,
      inputFormatters: obscure
          ? [FilteringTextInputFormatter.deny(RegExp(r'[\n\r]'))]
          : null,
      style: LumeType.body.copyWith(color: context.lume.textPrimary),
      cursorColor: context.lume.accent,
      decoration: InputDecoration(
        isDense: true,
        hintText: hint,
        hintStyle: LumeType.body.copyWith(color: context.lume.textTertiary),
        prefixIcon: Icon(
          icon,
          size: LumeSizes.panelRowIcon,
          color: context.lume.textSecondary,
        ),
        suffixIcon: trailing,
        filled: true,
        fillColor: context.lume.tile,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: LumeSpacing.sm,
          vertical: LumeSpacing.md,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(LumeRadius.sm),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(LumeRadius.sm),
          borderSide: BorderSide(color: context.lume.accent),
        ),
      ),
    ),
  );
}

class _EyeButton extends StatelessWidget {
  const _EyeButton({required this.shown, required this.onTap});

  final bool shown;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return IconButton(
      tooltip: shown ? l10n.osHidePassword : l10n.osShowPassword,
      onPressed: onTap,
      icon: Icon(
        shown ? LumeIcons.eyeOff : LumeIcons.eye,
        size: LumeSizes.panelRowIcon,
        color: context.lume.textSecondary,
      ),
    );
  }
}

/// The account's main button. Only one is [filled] at a time (UX-11):
/// Save key while there's no key, else Sign in; the other is outlined.
class _PrimaryButton extends StatelessWidget {
  const _PrimaryButton({
    required this.label,
    required this.busy,
    required this.onPressed,
    this.filled = true,
    super.key,
  });

  final String label;
  final bool busy;
  final VoidCallback onPressed;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final palette = context.lume;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(LumeRadius.sm),
    );
    const minimumSize = Size(96, 48);
    const padding = EdgeInsets.symmetric(horizontal: LumeSpacing.lg);
    final child = busy
        ? SizedBox.square(
            dimension: LumeSizes.panelRowIcon,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: palette.textPrimary,
            ),
          )
        : Text(label);
    if (!filled) {
      return OutlinedButton(
        onPressed: busy ? null : onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: palette.textPrimary,
          minimumSize: minimumSize,
          padding: padding,
          textStyle: LumeType.body,
          shape: shape,
        ),
        child: child,
      );
    }
    return FilledButton(
      onPressed: busy ? null : onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: palette.textPrimary,
        foregroundColor: palette.surface,
        disabledBackgroundColor: palette.accentMuted,
        disabledForegroundColor: palette.textSecondary,
        minimumSize: minimumSize,
        padding: padding,
        textStyle: LumeType.body,
        shape: shape,
      ),
      child: child,
    );
  }
}

class _QuietButton extends StatelessWidget {
  const _QuietButton({
    required this.label,
    required this.onPressed,
    this.icon,
    super.key,
  });

  final String label;
  final IconData? icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final style = TextButton.styleFrom(
      foregroundColor: context.lume.textPrimary,
      backgroundColor: context.lume.tile,
      minimumSize: const Size(0, LumeSizes.minHit),
      padding: const EdgeInsets.symmetric(horizontal: LumeSpacing.md),
      textStyle: LumeType.body,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(LumeRadius.sm),
      ),
    );
    final icon = this.icon;
    if (icon == null) {
      return TextButton(onPressed: onPressed, style: style, child: Text(label));
    }
    return TextButton.icon(
      onPressed: onPressed,
      style: style,
      icon: Icon(icon, size: LumeSizes.panelRowIcon),
      label: Text(label),
    );
  }
}

class _ErrorText extends StatelessWidget {
  const _ErrorText(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Padding(
        padding: const EdgeInsets.only(top: 2),
        child: Icon(
          LumeIcons.circleAlert,
          size: LumeSizes.panelRowIcon,
          color: context.lume.danger,
        ),
      ),
      const SizedBox(width: LumeSpacing.xs),
      Flexible(
        child: Text(
          text,
          style: LumeType.body.copyWith(color: context.lume.danger),
        ),
      ),
    ],
  );
}

class _Spinner extends StatelessWidget {
  const _Spinner();

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: LumeSizes.panelRowIcon,
    child: CircularProgressIndicator(
      strokeWidth: 2,
      color: context.lume.textSecondary,
    ),
  );
}
