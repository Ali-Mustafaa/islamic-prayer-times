import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:ui';

import 'package:android_alarm_manager_plus/android_alarm_manager_plus.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:path_provider/path_provider.dart';

import 'prayer_calc.dart';
import 'settings.dart';
import 'strings.dart';

const _audioExt = ['.mp3', '.m4a', '.aac', '.ogg', '.wav'];
const _playerPort = 'azan_player';
const _stopAction = 'stop_azan';
const _fgId = 77;

class Voice {
  final String id;
  final String name;
  final bool removable;
  const Voice(this.id, this.name, {this.removable = false});
}

String _prettyName(String path) {
  final base = path.split(RegExp(r'[\\/]')).last;
  final dot = base.lastIndexOf('.');
  return (dot > 0 ? base.substring(0, dot) : base).replaceAll(RegExp(r'[_\-]+'), ' ').trim();
}

/// Azan recordings: built-in ones dropped into assets/azan/ and ones the user
/// adds from their phone (copied into the app's own folder).
class Voices {
  static Future<Directory> _dir(String name) async {
    final d = Directory('${(await getApplicationSupportDirectory()).path}/$name');
    if (!await d.exists()) await d.create(recursive: true);
    return d;
  }

  /// Display names from assets/azan/voices.json, keyed by file name.
  static Future<Map<String, dynamic>> _names() async {
    try {
      return jsonDecode(await rootBundle.loadString('assets/azan/voices.json')) as Map<String, dynamic>;
    } catch (_) {
      return const {};
    }
  }

  static Future<List<Voice>> list(bool ar) async {
    final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
    final names = await _names();
    String nameOf(String asset) {
      final n = names[asset.split('/').last];
      return n is Map ? (n[ar ? 'ar' : 'en'] ?? n['ar'] ?? _prettyName(asset)) as String : _prettyName(asset);
    }

    final bundled = manifest
        .listAssets()
        .where((a) => a.startsWith('assets/azan/') && _audioExt.any(a.toLowerCase().endsWith))
        .map((a) => Voice('asset:$a', nameOf(a)));
    final userDir = await _dir('azan_user');
    final user = (await userDir.list().toList())
        .whereType<File>()
        .where((f) => _audioExt.any(f.path.toLowerCase().endsWith))
        .map((f) => Voice('file:${f.uri.pathSegments.last}', _prettyName(f.path), removable: true));
    return [
      Voice('default', tr('v_default', ar)),
      ...bundled,
      ...user,
      Voice('silent', tr('v_silent', ar)),
    ];
  }

  static Future<void> addFromFile(String sourcePath) async {
    final dir = await _dir('azan_user');
    final name = sourcePath.split(RegExp(r'[\\/]')).last;
    await File(sourcePath).copy('${dir.path}/$name');
  }

  static Future<void> remove(String id) async {
    if (!id.startsWith('file:')) return;
    final f = File('${(await _dir('azan_user')).path}/${id.substring(5)}');
    if (await f.exists()) await f.delete();
  }

  /// A playable file path for [id]; assets are copied out once so the
  /// background isolate can play them from disk. Null means "no sound".
  static Future<String?> resolve(String id) async {
    if (id == 'silent') return null;
    if (id.startsWith('file:')) {
      final f = File('${(await _dir('azan_user')).path}/${id.substring(5)}');
      if (await f.exists()) return f.path;
      id = 'default'; // the user deleted it; fall back to the tone
    }
    final asset = id.startsWith('asset:') ? id.substring(6) : 'assets/sounds/default_tone.wav';
    final cache = await _dir('azan_cache');
    final out = File('${cache.path}/${asset.split('/').last}');
    if (!await out.exists()) {
      try {
        final data = await rootBundle.load(asset);
        await out.writeAsBytes(data.buffer.asUint8List(), flush: true);
      } catch (_) {
        return id == 'default' ? null : resolve('default');
      }
    }
    return out.path;
  }
}

final _notifications = FlutterLocalNotificationsPlugin();

const _azanChannel = AndroidNotificationDetails(
  'azan_playing',
  'Azan',
  channelDescription: 'Shown while the azan is playing',
  importance: Importance.max,
  priority: Priority.max,
  playSound: false,
  ongoing: true,
  category: AndroidNotificationCategory.alarm,
  visibility: NotificationVisibility.public,
  actions: [AndroidNotificationAction(_stopAction, 'إيقاف / Stop', cancelNotification: true)],
);

const _alertChannel = AndroidNotificationDetails(
  'prayer_alert',
  'Prayer alerts',
  channelDescription: 'Prayer time and ta\'qibat reminders',
  importance: Importance.high,
  priority: Priority.high,
  category: AndroidNotificationCategory.reminder,
);

/// Called from the notification isolate when the user taps "Stop".
@pragma('vm:entry-point')
void onBackgroundNotification(NotificationResponse r) {
  if (r.actionId == _stopAction) stopAzan();
}

void stopAzan() => IsolateNameServer.lookupPortByName(_playerPort)?.send('stop');

Future<void> initNotifications({
  void Function(NotificationResponse r)? onTap,
}) async {
  await _notifications.initialize(
    settings: const InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      ),
    ),
    onDidReceiveNotificationResponse: (r) {
      if (r.actionId == _stopAction) {
        stopAzan();
      } else {
        onTap?.call(r);
      }
    },
    onDidReceiveBackgroundNotificationResponse: onBackgroundNotification,
  );
}

Future<String?> launchPayload() async {
  final d = await _notifications.getNotificationAppLaunchDetails();
  return d?.didNotificationLaunchApp == true ? d!.notificationResponse?.payload : null;
}

Future<void> requestPermissions() async {
  final android = _notifications
      .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
  await android?.requestNotificationsPermission();
  await android?.requestExactAlarmsPermission();
  await _notifications
      .resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>()
      ?.requestPermissions(alert: true, sound: true);
}

/// Entry point the alarm manager runs at prayer time, even if the app is closed.
@pragma('vm:entry-point')
Future<void> alarmCallback(int id, Map<String, dynamic> params) async {
  DartPluginRegistrant.ensureInitialized();
  await initNotifications();
  final prayer = params['prayer'] as String;
  final title = params['title'] as String;
  final body = params['body'] as String;

  if (params['type'] == 'taqib') {
    await _notifications.show(
        id: id, title: title, body: body,
        notificationDetails: const NotificationDetails(android: _alertChannel),
        payload: 'taqib:$prayer');
    return;
  }

  final path = params['path'] as String?;
  if (path == null || path.isEmpty) {
    await _notifications.show(
        id: id, title: title, body: body,
        notificationDetails: const NotificationDetails(android: _alertChannel),
        payload: 'taqib:$prayer');
  } else {
    await _playAzan(path, title, body, prayer);
  }

  // Keep the rolling week of alarms topped up even if the app is never opened.
  try {
    await scheduleAll(await Settings.load());
  } catch (_) {}
}

Future<void> _playAzan(String path, String title, String body, String prayer) async {
  final android = _notifications
      .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
  // A media foreground service keeps the process alive for the whole recording.
  await android?.startForegroundService(
    id: _fgId,
    title: title,
    body: body,
    notificationDetails: _azanChannel,
    payload: 'taqib:$prayer',
    foregroundServiceTypes: {AndroidServiceForegroundType.foregroundServiceTypeMediaPlayback},
  );

  final port = ReceivePort();
  IsolateNameServer.removePortNameMapping(_playerPort);
  IsolateNameServer.registerPortWithName(port.sendPort, _playerPort);
  final player = AudioPlayer();
  final done = Completer<void>();
  final sub = port.listen((_) {
    debugPrint('azan: stop requested');
    if (!done.isCompleted) done.complete();
  });
  player.onPlayerComplete.first.then((_) {
    debugPrint('azan: finished');
    if (!done.isCompleted) done.complete();
  });
  try {
    await player.setAudioContext(AudioContext(
      android: const AudioContextAndroid(
        usageType: AndroidUsageType.alarm,
        contentType: AndroidContentType.music,
        // requesting focus from a cold-started background process can stall prepare()
        audioFocus: AndroidAudioFocus.none,
      ),
    ));
    await player.play(DeviceFileSource(path));
    debugPrint('azan: playing $path');
    await done.future.timeout(const Duration(minutes: 8), onTimeout: () {});
  } catch (e, st) {
    debugPrint('azan: playback failed: $e $st');
  } finally {
    await player.stop();
    await player.dispose();
    await sub.cancel();
    IsolateNameServer.removePortNameMapping(_playerPort);
    await android?.stopForegroundService();
    // Leave a quiet notice behind that opens the ta'qibat.
    await _notifications.show(
        id: _fgId + 1, title: title, body: body,
        notificationDetails: const NotificationDetails(
            android: AndroidNotificationDetails('prayer_silent', 'Prayer notice',
                importance: Importance.defaultImportance, playSound: false)),
        payload: 'taqib:$prayer');
  }
}

const _days = 7;
int _azanId(int day, Prayer p) => 1000 + day * 10 + p.index;
int _taqibId(int day, Prayer p) => 2000 + day * 10 + p.index;

/// Re-creates the azan and ta'qibat alarms for the next [_days] days.
Future<void> scheduleAll(Settings s) async {
  if (!Platform.isAndroid) return;
  final ar = s.isAr;
  final now = DateTime.now();
  final paths = <Prayer, String?>{};
  for (final p in salatPrayers) {
    paths[p] = await Voices.resolve(s.voice[p] ?? 'default');
  }
  for (var day = 0; day < _days; day++) {
    final times = s.timesFor(DateTime(now.year, now.month, now.day + day));
    for (final p in salatPrayers) {
      await AndroidAlarmManager.cancel(_azanId(day, p));
      await AndroidAlarmManager.cancel(_taqibId(day, p));
      final at = times[p];
      if (s.azanOn[p] == true && at.isAfter(now)) {
        await AndroidAlarmManager.oneShotAt(at, _azanId(day, p), alarmCallback,
            alarmClock: true, exact: true, wakeup: true, allowWhileIdle: true,
            rescheduleOnReboot: true,
            params: {
              'type': 'azan',
              'prayer': p.name,
              'path': paths[p] ?? '',
              'title': '${tr('azanTime', ar)} ${prayerName(p, ar)}',
              'body': '${hm(at)} · ${s.useGps ? '' : (ar ? s.city.nameAr : s.city.nameEn)}',
            });
      }
      final taqibAt = at.add(Duration(minutes: s.taqibReminder));
      if (s.taqibReminder > 0 && taqibAt.isAfter(now)) {
        await AndroidAlarmManager.oneShotAt(taqibAt, _taqibId(day, p), alarmCallback,
            exact: true, wakeup: true, allowWhileIdle: true, rescheduleOnReboot: true,
            params: {
              'type': 'taqib',
              'prayer': p.name,
              'title': '${tr('taqibNotif', ar)} ${prayerName(p, ar)}',
              'body': tr('taqibNotifBody', ar),
            });
      }
    }
  }
}

/// Plays the dhuhr voice 10 seconds from now so the user can check it works.
Future<void> scheduleTest(Settings s) async {
  final ar = s.isAr;
  await AndroidAlarmManager.oneShotAt(
      DateTime.now().add(const Duration(seconds: 10)), 999, alarmCallback,
      alarmClock: true, exact: true, wakeup: true, allowWhileIdle: true,
      params: {
        'type': 'azan',
        'prayer': Prayer.dhuhr.name,
        'path': await Voices.resolve(s.voice[Prayer.dhuhr] ?? 'default') ?? '',
        'title': '${tr('azanTime', ar)} ${prayerName(Prayer.dhuhr, ar)}',
        'body': tr('testAzan', ar),
      });
}

/// In-app preview player for the voices screen.
class Preview {
  static final _player = AudioPlayer();
  static Future<void> play(String id) async {
    await _player.stop();
    final path = await Voices.resolve(id);
    if (path != null) await _player.play(DeviceFileSource(path));
  }

  static Future<void> stop() => _player.stop();
}
