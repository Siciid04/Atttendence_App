import 'package:flutter/material.dart';
import '../../services/supabase_service.dart';
import 'login_screen.dart';

/// Shown once when the app has no Supabase config. User enters URL + key here.
class SupabaseSetupScreen extends StatefulWidget {
  const SupabaseSetupScreen({super.key});

  @override
  State<SupabaseSetupScreen> createState() => _SupabaseSetupScreenState();
}

class _SupabaseSetupScreenState extends State<SupabaseSetupScreen> {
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
        _message = 'URL must start with https://';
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
        _message = 'Saved!';
        _isSuccess = true;
        _showRestartDialog();
      } else {
        _message = 'Invalid values. Use your real Supabase URL and anon key.';
        _isSuccess = false;
      }
    });
  }

  void _showRestartDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text('Almost done'),
        content: const Text(
          'Close the app completely (swipe it away from recent apps), then open it again. After that you can sign up and sign in.',
        ),
        actions: [
          FilledButton(
            onPressed: () {
              Navigator.of(context).pop(); // close dialog
              Navigator.of(context).pushReplacement(
                MaterialPageRoute(builder: (_) => const LoginScreen()),
              );
            },
            child: const Text('Continue to app'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Setup')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 24),
              Icon(
                Icons.cloud_sync,
                size: 64,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(height: 24),
              Text(
                'One-time setup',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                'Enter your Supabase details so you can sign up and use the app. Get them from supabase.com → your project → Settings → API.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Colors.grey.shade700,
                    ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),
              TextField(
                controller: _urlController,
                decoration: const InputDecoration(
                  labelText: 'Project URL',
                  hintText: 'https://xxxxx.supabase.co',
                  prefixIcon: Icon(Icons.link),
                ),
                keyboardType: TextInputType.url,
                autocorrect: false,
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _anonKeyController,
                decoration: const InputDecoration(
                  labelText: 'Anon / public key',
                  hintText: 'Paste the long key here',
                  prefixIcon: Icon(Icons.key),
                ),
                obscureText: true,
                autocorrect: false,
              ),
              if (_message != null) ...[
                const SizedBox(height: 20),
                Text(
                  _message!,
                  style: TextStyle(
                    fontSize: 14,
                    color: _isSuccess ? Colors.green : Colors.red,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
              const SizedBox(height: 32),
              FilledButton(
                onPressed: _isLoading ? null : _save,
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: _isLoading
                    ? const SizedBox(
                        height: 24,
                        width: 24,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text('Save and continue'),
              ),
              const SizedBox(height: 16),
              Text(
                'No Supabase project yet? Create a free one at supabase.com',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Colors.grey,
                    ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
