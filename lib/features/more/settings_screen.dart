// Material is still the widget library used by this app. The deprecation
// notice points at a package this project does not depend on yet.
// ignore: deprecated_member_use
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/prefs_readers.dart';
import '../../theme/design_tokens.dart';
import '../../widgets/td_feedback.dart';
import '../../widgets/td_ui.dart';

const String kOfflineModeKey = 'offline_mode';
const String kLanguageKey = 'app_language';

/// Settings: Offline Mode and the English | Bangla choice. There is no glass
/// or blur control. Preferences are read with type-checked readers.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _offline = false;
  String _language = 'en';
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      if (!mounted) {
        return;
      }
      setState(() {
        _offline = prefs.readBool(kOfflineModeKey, fallback: false);
        final String lang = prefs.readString(kLanguageKey, fallback: 'en');
        _language = lang == 'bn' ? 'bn' : 'en';
      });
    } on Object {
      // Defaults stay in place when preferences cannot be read.
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  Future<void> _save(String key, Object value) async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      if (value is bool) {
        await prefs.setBool(key, value);
      } else if (value is String) {
        await prefs.setString(key, value);
      }
    } on Object {
      if (mounted) {
        showTdMessage(context, 'Could not save this setting.');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(TdSpace.md),
              children: <Widget>[
                TdCard(
                  padding: EdgeInsets.zero,
                  child: SwitchListTile(
                    title: const Text('Offline Mode'),
                    subtitle: const Text('Work from saved data without sync.'),
                    value: _offline,
                    onChanged: (bool v) {
                      setState(() => _offline = v);
                      unawaited(_save(kOfflineModeKey, v));
                    },
                  ),
                ),
                const SizedBox(height: TdSpace.md),
                TdCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      const Text('Language'),
                      const SizedBox(height: TdSpace.sm),
                      SegmentedButton<String>(
                        segments: const <ButtonSegment<String>>[
                          ButtonSegment<String>(
                            value: 'en',
                            label: Text('English'),
                          ),
                          ButtonSegment<String>(
                            value: 'bn',
                            label: Text('Bangla'),
                          ),
                        ],
                        selected: <String>{_language},
                        onSelectionChanged: (Set<String> next) {
                          final String picked = next.first;
                          setState(() => _language = picked);
                          unawaited(_save(kLanguageKey, picked));
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}
