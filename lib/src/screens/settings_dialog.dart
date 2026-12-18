import 'package:flutter/material.dart';

import '../api/api_client.dart';
import '../state/atlas_controller.dart';
import '../theme/atlas_theme.dart';
import '../widgets/atlas_widgets.dart';

Future<void> showAtlasSettings(
  BuildContext context,
  AtlasController controller,
) {
  return showDialog<void>(
    context: context,
    builder: (context) => AtlasSettingsDialog(controller: controller),
  );
}

class AtlasSettingsDialog extends StatefulWidget {
  const AtlasSettingsDialog({super.key, required this.controller});

  final AtlasController controller;

  @override
  State<AtlasSettingsDialog> createState() => _AtlasSettingsDialogState();
}

class _AtlasSettingsDialogState extends State<AtlasSettingsDialog> {
  late final TextEditingController _serverController;
  late final TextEditingController _tokenController;
  late final TextEditingController _usernameController;
  late final TextEditingController _passwordController;
  bool _busy = false;
  bool _obscurePassword = true;

  @override
  void initState() {
    super.initState();
    _serverController = TextEditingController(
      text: widget.controller.api.baseUrl,
    );
    _tokenController = TextEditingController(
      text: widget.controller.adminToken,
    );
    _usernameController = TextEditingController(
      text: widget.controller.username,
    );
    _passwordController = TextEditingController();
  }

  @override
  void dispose() {
    _serverController.dispose();
    _tokenController.dispose();
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _busy = true);
    try {
      final url = _serverController.text.trim();
      final serverChanged = url != widget.controller.api.baseUrl;
      if (serverChanged) {
        if (url.isNotEmpty) ApiClient.validateBaseUrl(url);
        await widget.controller.setServer(
          url,
          token: _tokenController.text.trim(),
        );
      } else {
        await widget.controller.setAdminToken(_tokenController.text.trim());
      }
      if (!mounted) return;
      showAtlasMessage(context, 'Atlas settings saved.');
      Navigator.of(context).pop();
    } catch (error) {
      if (!mounted) return;
      setState(() => _busy = false);
      showAtlasMessage(context, error.toString(), error: true);
    }
  }

  Future<void> _login() async {
    if (_usernameController.text.trim().isEmpty ||
        _passwordController.text.isEmpty) {
      showAtlasMessage(
        context,
        'Enter your username and password.',
        error: true,
      );
      return;
    }
    setState(() => _busy = true);
    try {
      await widget.controller.login(
        _usernameController.text,
        _passwordController.text,
      );
      _passwordController.clear();
      if (!mounted) return;
      setState(() => _busy = false);
      showAtlasMessage(context, 'Signed in to Atlas.');
    } catch (error) {
      if (!mounted) return;
      setState(() => _busy = false);
      showAtlasMessage(context, error.toString(), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    return Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560, maxHeight: 760),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 22, 12, 12),
              child: Row(
                children: <Widget>[
                  const AtlasLogo(size: 38),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          'Atlas settings',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        Text(
                          'Server, appearance and account',
                          style: TextStyle(
                            color: context.atlas.muted,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text('CONNECTION', style: _labelStyle(context)),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _serverController,
                      decoration: const InputDecoration(
                        labelText: 'Atlas server URL',
                        hintText: 'http://192.168.1.10:8085',
                        prefixIcon: Icon(Icons.dns_outlined),
                      ),
                      keyboardType: TextInputType.url,
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _tokenController,
                      obscureText: true,
                      decoration: const InputDecoration(
                        labelText: 'Admin API token (optional)',
                        prefixIcon: Icon(Icons.key_outlined),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Leave the URL empty to use the local server default. Android emulators use 10.0.2.2; other native platforms use 127.0.0.1.',
                      style: TextStyle(
                        color: context.atlas.muted,
                        fontSize: 11,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 24),
                    Text('APPEARANCE', style: _labelStyle(context)),
                    const SizedBox(height: 12),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Dark theme'),
                      subtitle: Text(
                        controller.isDark
                            ? 'Currently dark'
                            : 'Currently light',
                        style: TextStyle(color: context.atlas.muted),
                      ),
                      value: controller.isDark,
                      onChanged: controller.setDark,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Accent color',
                      style: TextStyle(color: context.atlas.muted),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 12,
                      children: List<Widget>.generate(
                        AtlasAccent.values.length,
                        (index) {
                          final selected = controller.accentIndex == index;
                          return InkWell(
                            onTap: () => controller.setAccent(index),
                            borderRadius: BorderRadius.circular(24),
                            child: Container(
                              width: 42,
                              height: 42,
                              decoration: BoxDecoration(
                                color: _accentColor(index),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: selected
                                      ? context.atlas.text
                                      : Colors.transparent,
                                  width: 3,
                                ),
                              ),
                              child: selected
                                  ? Icon(
                                      Icons.check,
                                      color: Colors.white,
                                      size: 20,
                                    )
                                  : null,
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 28),
                    Text('ACCOUNT', style: _labelStyle(context)),
                    const SizedBox(height: 8),
                    Text(
                      controller.username.isEmpty
                          ? 'Multi-user Atlas servers use a username, password and session token.'
                          : 'Signed in as ${controller.username}',
                      style: TextStyle(
                        color: context.atlas.muted,
                        fontSize: 12,
                      ),
                    ),
                    if (controller.username.isEmpty) ...<Widget>[
                      const SizedBox(height: 12),
                      TextField(
                        controller: _usernameController,
                        decoration: const InputDecoration(
                          labelText: 'Username',
                          prefixIcon: Icon(Icons.person_outline),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _passwordController,
                        obscureText: _obscurePassword,
                        decoration: InputDecoration(
                          labelText: 'Password',
                          prefixIcon: const Icon(Icons.lock_outline),
                          suffixIcon: IconButton(
                            tooltip: _obscurePassword
                                ? 'Show password'
                                : 'Hide password',
                            onPressed: () => setState(
                              () => _obscurePassword = !_obscurePassword,
                            ),
                            icon: Icon(
                              _obscurePassword
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: OutlinedButton.icon(
                          onPressed: _busy ? null : _login,
                          icon: const Icon(Icons.login),
                          label: const Text('Sign in'),
                        ),
                      ),
                    ] else ...<Widget>[
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        onPressed: _busy
                            ? null
                            : () async {
                                try {
                                  await controller.logout();
                                  if (mounted) setState(() {});
                                } catch (error) {
                                  if (mounted) {
                                    showAtlasMessage(
                                      context,
                                      error.toString(),
                                      error: true,
                                    );
                                  }
                                }
                              },
                        icon: const Icon(Icons.logout),
                        label: const Text('Sign out'),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: <Widget>[
                  TextButton(
                    onPressed: _busy ? null : () => Navigator.of(context).pop(),
                    child: const Text('Cancel'),
                  ),
                  const SizedBox(width: 8),
                  FilledButton.icon(
                    onPressed: _busy ? null : _save,
                    icon: _busy
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.check),
                    label: const Text('Save settings'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  TextStyle _labelStyle(BuildContext context) => TextStyle(
    color: context.atlas.muted,
    fontSize: 11,
    fontWeight: FontWeight.w700,
    letterSpacing: 1.1,
  );

  Color _accentColor(int index) {
    switch (index) {
      case 0:
        return const Color(0xFFF59879);
      case 1:
        return const Color(0xFF73B7FF);
      case 2:
        return const Color(0xFF72D6A0);
      default:
        return const Color(0xFFC2A0FF);
    }
  }
}
