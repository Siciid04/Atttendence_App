import 'package:flutter/material.dart';
import '../../services/supabase_service.dart';

class ConfigureSupabaseDialog extends StatefulWidget {
  const ConfigureSupabaseDialog({super.key});

  @override
  State<ConfigureSupabaseDialog> createState() => _ConfigureSupabaseDialogState();
}

class _ConfigureSupabaseDialogState extends State<ConfigureSupabaseDialog> {
  final _urlController = TextEditingController();
  final _anonKeyController = TextEditingController();
  bool _isLoading = false;
  String? _message;
  bool _isSuccess = false;

  @override
  void initState() {
    super.initState();
    _loadSaved();
  }

  Future<void> _loadSaved() async {
    final config = await SupabaseService.getSavedConfig();
    if (mounted) {
      _urlController.text = config.url;
      _anonKeyController.text = config.anonKey;
    }
  }

  @override
  void dispose() {
    _urlController.dispose();
    _anonKeyController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final url = _urlController.text.trim();
    final anonKey = _anonKeyController.text.trim();
    if (url.isEmpty || anonKey.isEmpty) {
      setState(() {
        _message = 'Please enter both URL and Anon Key';
        _isSuccess = false;
      });
      return;
    }
    if (!url.startsWith('https://')) {
      setState(() {
        _message = 'URL should start with https://';
        _isSuccess = false;
      });
      return;
    }
    setState(() {
      _isLoading = true;
      _message = null;
    });
    final ok = await SupabaseService.saveSupabaseConfig(url, anonKey);
    if (!mounted) return;
    setState(() {
      _isLoading = false;
      if (ok) {
        _message =
            'Saved. Fully close the app and open it again, then try Sign Up or Sign In.';
        _isSuccess = true;
      } else {
        _message = 'Invalid values. Use your real Supabase URL and anon key.';
        _isSuccess = false;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Configure Supabase'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Get these from Supabase Dashboard → Project Settings → API',
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _urlController,
              decoration: const InputDecoration(
                labelText: 'Project URL',
                hintText: 'https://xxxxx.supabase.co',
              ),
              keyboardType: TextInputType.url,
              autocorrect: false,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _anonKeyController,
              decoration: const InputDecoration(
                labelText: 'Anon / public key',
                hintText: 'eyJhbG...',
              ),
              obscureText: true,
              autocorrect: false,
            ),
            if (_message != null) ...[
              const SizedBox(height: 16),
              Text(
                _message!,
                style: TextStyle(
                  fontSize: 13,
                  color: _isSuccess ? Colors.green : Colors.red,
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isLoading ? null : () => Navigator.of(context).pop(),
          child: const Text('Close'),
        ),
        FilledButton(
          onPressed: _isLoading ? null : _save,
          child: _isLoading
              ? const SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Save'),
        ),
      ],
    );
  }
}
