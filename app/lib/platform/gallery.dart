import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:mime/mime.dart';
import 'package:path/path.dart' as p;

import '../core/host.dart';
import '../core/i18n.dart';

/// Photos and videos a phone receives go straight to Photos (iPhone) or the
/// gallery (Android), like AirDrop: the native side moves them there
/// (`saveToGallery` on `sidekick/ios` and `sidekick/android`). Everything
/// else stays in the receive folder.
abstract final class Gallery {
  static bool get supported => Host.isIOS || Host.isAndroid;

  /// What the phone calls its library, for messages.
  static String get name => Host.isIOS ? tr('Photos') : tr('the gallery');

  // What each library can show. iPhone Photos can't play WebM or MKV.
  static const _photos = {'.jpg', '.jpeg', '.png', '.gif', '.heic', '.heif', '.webp', '.dng'};
  static const _videos = {'.mp4', '.mov', '.m4v', '.3gp'};
  static const _androidVideos = {'.webm', '.mkv'};

  /// 'photo', 'video', or null when [path] isn't something the library takes.
  static String? kindOf(String path, {bool android = false}) {
    final ext = p.extension(path).toLowerCase();
    if (_photos.contains(ext)) return 'photo';
    if (_videos.contains(ext) || (android && _androidVideos.contains(ext))) return 'video';
    return null;
  }

  static MethodChannel get _channel => MethodChannel(Host.isIOS ? 'sidekick/ios' : 'sidekick/android');

  /// Moves [file] into the library. [why] is null when it's there (with
  /// [uri], where it is on Android), otherwise why not (the file then stays
  /// where it is).
  static Future<({String? why, String? uri})> save(File file) async {
    final kind = kindOf(file.path, android: Host.isAndroid);
    if (kind == null) return (why: tr('not a photo or video'), uri: null);
    try {
      final uri = await _channel.invokeMethod<String>('saveToGallery', {
        'path': file.path,
        'video': kind == 'video',
        'mime': lookupMimeType(file.path) ?? (kind == 'video' ? 'video/mp4' : 'image/jpeg'),
      });
      return (why: null, uri: uri);
    } on PlatformException catch (e) {
      return (why: e.message ?? e.code, uri: null);
    } on MissingPluginException {
      return (why: tr('not supported on this device'), uri: null);
    }
  }

  /// Photos and videos to send, from Android's photo picker (Galleries.kt):
  /// file_picker asks for both kinds in a way that opens the Files app. Null
  /// when this device has no such picker.
  static Future<List<File>?> pick() async {
    if (!Host.isAndroid) return null;
    try {
      final paths = await _channel.invokeListMethod<String>('pickMedia');
      return [for (final path in paths ?? const <String>[]) File(path)];
    } on PlatformException catch (e) {
      debugPrint('Sidekick: pickMedia: $e');
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  /// Opens Photos / the gallery, at [uri] if it's known (or, on Android, at
  /// what Sidekick saved there as [name]).
  static Future<void> open([String? uri, String? name]) async {
    try {
      await _channel.invokeMethod('openGallery', {'uri': ?uri, 'name': ?name});
    } catch (e) {
      debugPrint('Sidekick: openGallery: $e');
    }
  }
}
