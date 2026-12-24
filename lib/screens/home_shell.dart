import 'dart:async';

import 'package:camera/camera.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/app_constants.dart';
import '../models/app_settings.dart';
import '../models/sign_entry.dart';
import '../services/camera_service.dart';
import '../services/dictionary_service.dart';
import '../services/permission_service.dart';
import '../services/speech_service.dart';
import '../services/tts_service.dart';
import '../services/update_service.dart';
import '../widgets/algerian_identity.dart';
import '../widgets/update_dialog.dart';
import 'communication_screen.dart';
import 'dictionary_screen.dart';
import 'settings_screen.dart';
import 'sign_to_speech_screen.dart';

/// الهيكل الرئيسي للتطبيق الذي يربط الشاشات الأربع والخدمات الفعلية.
class HomeShell extends StatefulWidget {
  final DictionaryService? dictionaryService;
  final UpdateService? updateService;
  final bool enableAutoStartupChecks;

  const HomeShell({
    super.key,
    this.dictionaryService,
    this.updateService,
    this.enableAutoStartupChecks = true,
  });

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  late final DictionaryService _dictionaryService;
  late final UpdateService _updateService;
  final PermissionService _permissionService = const PermissionService();
  final SpeechService _speechService = SpeechService();
  final TtsService _ttsService = TtsService();
  final CameraService _cameraService = CameraService();

  int _currentTab = 0;

  bool _isLoading = true;
  AvatarGender _gender = AvatarGender.male;
  double _speed = 1.0;
  bool _autoCheckUpdates = true;
  String _appVersion = '1.0.0';

  SignEntry? _currentEntry;
  List<SignEntry> _sequence = const [];
  int _sequenceIndex = 0;
  Timer? _sequenceTimer;

  String _spokenText = 'السلام عليكم، كيف حالك؟';
  String _latestPartialWords = '';
  bool _didTranslateSpeech = false;
  bool _isListening = false;

  String _detectedSentence = 'أحتاج إلى مساعدة، من فضلك';
  bool _isSpeaking = false;
  Timer? _ttsSafetyTimer;
  String? _cameraStatusMessage;

  bool _isSyncingDict = false;
  bool _isCheckingUpdates = false;
  String? _settingsStatusMessage;

  static const _tabTitles = [
    AppConstants.appName,
    'إشارة ← صوت',
    'القاموس',
    'الإعدادات',
  ];

  static const _quickIds = [
    'salam',
    'shukran',
    'ma',
    'naam',
    'ayna',
    'ithnan',
    'taam',
    'musaada',
    'mustashfa',
  ];

  @override
  void initState() {
    super.initState();
    _dictionaryService = widget.dictionaryService ?? DictionaryService();
    _updateService = widget.updateService ?? UpdateService();
    _initialize();
  }

  @override
  void dispose() {
    _sequenceTimer?.cancel();
    _ttsSafetyTimer?.cancel();
    unawaited(_speechService.cancel());
    unawaited(_ttsService.dispose());
    unawaited(_cameraService.dispose());
    super.dispose();
  }

  Future<void> _initialize() async {
    if (_dictionaryService.entries.isNotEmpty) {
      _currentEntry = _dictionaryService.entries.first;
      _isLoading = false;
      unawaited(_loadPreferencesAndVersion());
      return;
    }

    await _loadPreferencesAndVersion();
    try {
      await _dictionaryService.loadDictionary();
    } catch (_) {
      // سيبقى القاموس فارغاً مؤقتاً مع إمكانية إعادة التحميل
    }

    if (!mounted) return;
    setState(() {
      _currentEntry = _dictionaryService.entries.isNotEmpty
          ? _dictionaryService.entries.first
          : null;
      _isLoading = false;
    });

    if (widget.enableAutoStartupChecks && _autoCheckUpdates) {
      unawaited(_silentStartupSync());
    }
  }

  Future<void> _loadPreferencesAndVersion() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedGender = prefs.getString(AppConstants.prefAvatarGender);
      final savedSpeed = prefs.getDouble(AppConstants.prefAnimationSpeed);
      final savedAutoCheck = prefs.getBool(AppConstants.prefAutoCheckUpdates);
      final installed = await _updateService.getInstalledVersion();

      if (!mounted) return;
      setState(() {
        _gender = savedGender == 'female'
            ? AvatarGender.female
            : AvatarGender.male;
        if (savedSpeed != null &&
            AppConstants.supportedSpeeds.contains(savedSpeed)) {
          _speed = savedSpeed;
        }
        _autoCheckUpdates = savedAutoCheck ?? true;
        _appVersion = installed.version;
      });
    } catch (_) {
      // في الاختبارات أو عند عدم توفر التخزين تبقى الإعدادات الافتراضية
    }
  }

  /// فحص هادئ في الخلفية عند التشغيل لتحديث القاموس والتأكد من إصدار التطبيق.
  Future<void> _silentStartupSync() async {
    final dictResult = await _dictionaryService.syncWithRemote();
    if (mounted && dictResult.status == DictionarySyncStatus.updated) {
      setState(() {});
      _showHint(dictResult.messageAr);
    }

    final updateResult = await _updateService.checkForUpdates();
    if (!mounted) return;
    if (updateResult.status == AppUpdateStatus.updateAvailable &&
        updateResult.remoteInfo != null) {
      await UpdateDialog.show(
        context,
        versionInfo: updateResult.remoteInfo!,
        updateService: _updateService,
        permissionService: _permissionService,
      );
    }
  }

  Future<void> _updateGender(AvatarGender value) async {
    setState(() => _gender = value);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        AppConstants.prefAvatarGender,
        value == AvatarGender.female ? 'female' : 'male',
      );
    } catch (_) {}
  }

  Future<void> _updateSpeed(double value) async {
    setState(() => _speed = value);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setDouble(AppConstants.prefAnimationSpeed, value);
    } catch (_) {}
  }

  Future<void> _updateAutoCheck(bool value) async {
    setState(() => _autoCheckUpdates = value);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(AppConstants.prefAutoCheckUpdates, value);
    } catch (_) {}
  }

  List<SignEntry> get _quickEntries {
    final byId = {for (final e in _dictionaryService.entries) e.id: e};
    final ordered = <SignEntry>[];
    for (final id in _quickIds) {
      final item = byId[id];
      if (item != null) ordered.add(item);
    }
    if (ordered.isEmpty) return _dictionaryService.entries.take(8).toList();
    return ordered;
  }

  void _selectEntry(SignEntry entry, {bool jumpToHome = false}) {
    _sequenceTimer?.cancel();
    setState(() {
      _currentEntry = entry;
      _spokenText = entry.word;
      _sequence = [entry];
      _sequenceIndex = 0;
      if (jumpToHome) _currentTab = 0;
    });
  }

  void _handleTypedText(String text) {
    _sequenceTimer?.cancel();
    final matches = _dictionaryService.translateSentenceToSigns(text);
    if (matches.isEmpty) {
      final fallback = _dictionaryService.findBestMatch(text);
      if (fallback != null) {
        _selectEntry(fallback.entry);
        return;
      }
      setState(() => _spokenText = text);
      _showHint('لم يتم العثور على إشارة مطابقة داخل القاموس الحالي.');
      return;
    }

    final seq = matches.map((m) => m.entry).toList();
    setState(() {
      _spokenText = text;
      _sequence = seq;
      _sequenceIndex = 0;
      _currentEntry = seq.first;
    });

    if (seq.length > 1) {
      final stepMs = (2200 / _speed.clamp(0.5, 1.5)).round();
      _sequenceTimer = Timer.periodic(Duration(milliseconds: stepMs), (timer) {
        if (!mounted || _sequenceIndex >= _sequence.length - 1) {
          timer.cancel();
          return;
        }
        setState(() {
          _sequenceIndex++;
          _currentEntry = _sequence[_sequenceIndex];
        });
      });
    }
  }

  void _finalizePendingSpeech() {
    final pending = _latestPartialWords.trim();
    if (!_didTranslateSpeech && pending.isNotEmpty) {
      _didTranslateSpeech = true;
      _handleTypedText(pending);
    }
  }

  Future<void> _handleMicPressed() async {
    if (_isListening) {
      await _speechService.stopListening();
      if (mounted) {
        setState(() => _isListening = false);
        _finalizePendingSpeech();
      }
      return;
    }

    final perm = await _permissionService.requestMicrophone();
    if (!perm.granted) {
      _showPermissionHint(perm);
      return;
    }

    setState(() {
      _isListening = true;
      _latestPartialWords = '';
      _didTranslateSpeech = false;
    });

    final started = await _speechService.startListening(
      onResult: (words, isFinal) {
        if (!mounted) return;
        final cleaned = words.trim();
        if (cleaned.isNotEmpty) {
          _latestPartialWords = cleaned;
          setState(() => _spokenText = cleaned);
        }
        if (isFinal) {
          setState(() => _isListening = false);
          _finalizePendingSpeech();
        }
      },
      onStatus: (status) {
        if (!mounted) return;
        if (status == 'done' || status == 'notListening') {
          setState(() => _isListening = false);
          _finalizePendingSpeech();
        }
      },
      onError: (message) {
        if (!mounted) return;
        setState(() => _isListening = false);
        _finalizePendingSpeech();
        _showHint(message);
      },
    );

    if (!started && mounted) {
      setState(() => _isListening = false);
      if (_speechService.lastError != null) {
        _showHint(_speechService.lastError!);
      }
    }
  }

  Future<void> _handleSpeakPressed() async {
    final text = _detectedSentence.trim();
    if (text.isEmpty) {
      _showHint('لا توجد جملة لنطقها حالياً.');
      return;
    }

    _ttsSafetyTimer?.cancel();
    setState(() => _isSpeaking = true);

    final ready = await _ttsService.initialize(
      onStart: () {
        if (mounted) setState(() => _isSpeaking = true);
      },
      onComplete: () {
        _ttsSafetyTimer?.cancel();
        if (mounted) setState(() => _isSpeaking = false);
      },
      onError: (err) {
        _ttsSafetyTimer?.cancel();
        if (mounted) {
          setState(() => _isSpeaking = false);
          _showHint('تعذر النطق الصوتي: تأكد من تثبيت صوت عربي في إعدادات الهاتف.');
        }
      },
    );

    if (!ready) {
      if (mounted) {
        setState(() => _isSpeaking = false);
        _showHint(
          _ttsService.lastError ??
              'خدمة النطق العربي غير متاحة على هذا الجهاز حالياً.',
        );
      }
      return;
    }

    final ok = await _ttsService.speak(text);
    if (!ok) {
      if (mounted) {
        setState(() => _isSpeaking = false);
        _showHint(
          _ttsService.lastError ??
              'تعذر تشغيل النطق الصوتي العربي على هذا الجهاز.',
        );
      }
      return;
    }

    // مؤقت أمان لإعادة الزر لحالته الطبيعية إذا لم يُرسل محرك الهاتف إشارة الانتهاء
    _ttsSafetyTimer = Timer(const Duration(seconds: 8), () {
      if (mounted && _isSpeaking) setState(() => _isSpeaking = false);
    });
  }

  Future<void> _ensureCameraReady() async {
    if (_cameraService.isInitialized) return;
    final perm = await _permissionService.requestCamera();
    if (!perm.granted) {
      if (mounted) {
        setState(() => _cameraStatusMessage = perm.messageAr);
      }
      _showPermissionHint(perm);
      return;
    }

    final ok = await _cameraService.initialize(preferFront: true);
    if (!mounted) return;
    setState(() {
      _cameraStatusMessage = ok
          ? null
          : (_cameraService.errorMessage ?? 'تعذر تشغيل الكاميرا.');
    });
  }

  Future<void> _handleSwitchCamera() async {
    await _cameraService.switchCamera();
    if (mounted) setState(() {});
  }

  Future<void> _handleSyncDictionary() async {
    setState(() {
      _isSyncingDict = true;
      _settingsStatusMessage = null;
    });
    final result = await _dictionaryService.syncWithRemote();
    if (!mounted) return;
    setState(() {
      _isSyncingDict = false;
      _settingsStatusMessage = result.messageAr;
    });
  }

  Future<void> _handleCheckUpdates() async {
    setState(() {
      _isCheckingUpdates = true;
      _settingsStatusMessage = null;
    });
    final result = await _updateService.checkForUpdates();
    if (!mounted) return;
    setState(() {
      _isCheckingUpdates = false;
      _settingsStatusMessage = result.messageAr;
    });

    if (result.status == AppUpdateStatus.updateAvailable &&
        result.remoteInfo != null) {
      await UpdateDialog.show(
        context,
        versionInfo: result.remoteInfo!,
        updateService: _updateService,
        permissionService: _permissionService,
      );
    }
  }

  void _showPermissionHint(PermissionCheckResult perm) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(perm.messageAr),
          behavior: SnackBarBehavior.floating,
          action: perm.permanentlyDenied
              ? SnackBarAction(
                  label: 'الإعدادات',
                  onPressed: _permissionService.openSettings,
                )
              : null,
        ),
      );
  }

  void _showHint(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
        ),
      );
  }

  void _onTabSelected(int index) {
    if (mounted) {
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
    }
    setState(() => _currentTab = index);
    if (index == 1 && !_cameraService.isInitialized) {
      unawaited(_ensureCameraReady());
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = _tabTitles[_currentTab];
    final controller = _cameraService.controller;

    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        bottom: const AlgerianFlagRibbon(height: 3.5),
        actions: [
          Padding(
            padding: const EdgeInsets.only(left: 12),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: const Color(0xFF4FC0D0).withValues(alpha: 0.45),
                ),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AlgerianFlagBadge(width: 20, height: 13),
                  SizedBox(width: 5),
                  Text(
                    'DZ',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      body: AlgerianBackground(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : IndexedStack(
                index: _currentTab,
                children: [
                  CommunicationScreen(
                    currentEntry: _currentEntry,
                    quickEntries: _quickEntries,
                    gender: _gender,
                    speed: _speed,
                    spokenText: _spokenText,
                    isListening: _isListening,
                    sequence: _sequence,
                    sequenceIndex: _sequenceIndex,
                    onGenderChanged: _updateGender,
                    onSpeedChanged: _updateSpeed,
                    onSelectEntry: _selectEntry,
                    onSubmitText: _handleTypedText,
                    onMicPressed: _handleMicPressed,
                  ),
                  SignToSpeechScreen(
                    detectedSentence: _detectedSentence,
                    isSpeaking: _isSpeaking,
                    cameraStatusMessage: _cameraStatusMessage,
                    cameraPreview:
                        controller != null && _cameraService.isInitialized
                        ? CameraPreview(controller)
                        : null,
                    onSwitchCamera: _cameraService.canSwitchCamera
                        ? _handleSwitchCamera
                        : null,
                    onEnableCamera: _ensureCameraReady,
                    onSpeakPressed: _handleSpeakPressed,
                    onClearPressed: () {
                      unawaited(_ttsService.stop());
                      setState(() {
                        _isSpeaking = false;
                        _detectedSentence = '';
                      });
                    },
                  ),
                  DictionaryScreen(
                    dictionaryService: _dictionaryService,
                    onSelectEntry: (entry) =>
                        _selectEntry(entry, jumpToHome: true),
                  ),
                  SettingsScreen(
                    gender: _gender,
                    speed: _speed,
                    autoCheckUpdates: _autoCheckUpdates,
                    appVersion: _appVersion,
                    dictionaryVersion: _dictionaryService.version,
                    dictionaryEntryCount: _dictionaryService.entries.length,
                    isSyncingDictionary: _isSyncingDict,
                    isCheckingUpdates: _isCheckingUpdates,
                    statusMessage: _settingsStatusMessage,
                    onGenderChanged: _updateGender,
                    onSpeedChanged: _updateSpeed,
                    onAutoCheckChanged: _updateAutoCheck,
                    onSyncDictionary: _handleSyncDictionary,
                    onCheckUpdates: _handleCheckUpdates,
                  ),
                ],
              ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentTab,
        onDestinationSelected: _onTabSelected,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.record_voice_over_outlined),
            selectedIcon: Icon(Icons.record_voice_over_rounded),
            label: 'تواصل',
          ),
          NavigationDestination(
            icon: Icon(Icons.camera_alt_outlined),
            selectedIcon: Icon(Icons.camera_alt_rounded),
            label: 'كاميرا',
          ),
          NavigationDestination(
            icon: Icon(Icons.menu_book_outlined),
            selectedIcon: Icon(Icons.menu_book_rounded),
            label: 'القاموس',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings_rounded),
            label: 'الإعدادات',
          ),
        ],
      ),
    );
  }
}
