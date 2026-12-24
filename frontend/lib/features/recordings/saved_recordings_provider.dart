import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_thumbnail/video_thumbnail.dart';

import '../../core/local_file_storage.dart';

part 'data/saved_recordings_repository.dart';

final savedRecordingsProvider =
    AsyncNotifierProvider<SavedRecordingsNotifier, List<SavedWorkoutVideo>>(
  SavedRecordingsNotifier.new,
);

@immutable
class SavedWorkoutVideo {
  final String id;
  final String path;
  final DateTime createdAt;
  final int durationSeconds;
  final int calloutsCompleted;
  final String? thumbnailPath;

  const SavedWorkoutVideo({
    required this.id,
    required this.path,
    required this.createdAt,
    required this.durationSeconds,
    required this.calloutsCompleted,
    this.thumbnailPath,
  });

  Duration get duration => Duration(seconds: durationSeconds);

  String get fileName {
    final segments = path.split(RegExp(r'[/\\]'));
    return segments.lastWhere(
      (segment) => segment.isNotEmpty,
      orElse: () => id,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'path': path,
      'createdAt': createdAt.toIso8601String(),
      'durationSeconds': durationSeconds,
      'calloutsCompleted': calloutsCompleted,
      if (thumbnailPath != null) 'thumbnailPath': thumbnailPath,
    };
  }

  factory SavedWorkoutVideo.fromMap(Map<String, dynamic> map) {
    final rawDate = map['createdAt'] as String?;
    return SavedWorkoutVideo(
      id: map['id'] as String? ?? '',
      path: map['path'] as String? ?? '',
      createdAt: rawDate == null
          ? DateTime.fromMillisecondsSinceEpoch(0)
          : DateTime.tryParse(rawDate) ??
              DateTime.fromMillisecondsSinceEpoch(0),
      durationSeconds: (map['durationSeconds'] as num?)?.toInt() ?? 0,
      calloutsCompleted: (map['calloutsCompleted'] as num?)?.toInt() ?? 0,
      thumbnailPath: map['thumbnailPath'] as String?,
    );
  }

  SavedWorkoutVideo withThumbnailPath(String? path) {
    return SavedWorkoutVideo(
      id: id,
      path: this.path,
      createdAt: createdAt,
      durationSeconds: durationSeconds,
      calloutsCompleted: calloutsCompleted,
      thumbnailPath: path,
    );
  }
}

class SavedRecordingsNotifier extends AsyncNotifier<List<SavedWorkoutVideo>> {
  @override
  Future<List<SavedWorkoutVideo>> build() async {
    return _loadVideos();
  }

  Future<SavedRecordingsRepository> _repository() async {
    return SavedRecordingsRepository(await SharedPreferences.getInstance());
  }

  Future<SavedWorkoutVideo?> saveWorkoutVideo({
    required String sourcePath,
    required Duration duration,
    required int calloutsCompleted,
    String? userName,
    DateTime? createdAt,
  }) async {
    final source = File(sourcePath);
    if (!await source.exists()) return null;

    final savedAt = createdAt ?? DateTime.now();
    final id = savedAt.microsecondsSinceEpoch.toString();
    final destination = await LocalStoragePaths.nextRecordingFile(
      SavedWorkoutVideoFileNames.fileName(
        savedAt: savedAt,
        userName: userName,
        calloutsCompleted: calloutsCompleted,
      ),
    );
    await destination.parent.create(recursive: true);
    await source.copy(destination.path);
    final thumbnailPath = await _createThumbnail(destination.path);

    final video = SavedWorkoutVideo(
      id: id,
      path: destination.path,
      createdAt: savedAt,
      durationSeconds: duration.inSeconds,
      calloutsCompleted: calloutsCompleted,
      thumbnailPath: thumbnailPath,
    );
    final current = [...(state.value ?? await _loadVideos())];
    final next = [video, ...current]..sort(_newestFirst);
    state = AsyncValue.data(next);
    await _saveVideos(next);
    return video;
  }

  Future<void> deleteVideo(String id) async {
    final current = [...(state.value ?? await _loadVideos())];
    final target = current.where((video) => video.id == id).firstOrNull;
    if (target != null) {
      await LocalFileStorage.deleteLocalFileIfExists(
        target.path,
        debugLabel: 'Error deleting saved workout video',
      );
      final thumbnailPath = target.thumbnailPath;
      if (thumbnailPath != null) {
        await LocalFileStorage.deleteLocalFileIfExists(
          thumbnailPath,
          debugLabel: 'Error deleting saved workout thumbnail',
        );
      }
    }

    final next = current.where((video) => video.id != id).toList();
    state = AsyncValue.data(next);
    await _saveVideos(next);
  }

  Future<void> refreshLibrary() async {
    state = const AsyncValue.loading();
    state = AsyncValue.data(await _loadVideos());
  }

  Future<List<SavedWorkoutVideo>> _loadVideos() async {
    try {
      final repository = await _repository();
      final videos = repository.loadVideos();
      final existing = <SavedWorkoutVideo>[];
      var libraryChanged = false;
      for (final video in videos) {
        if (await LocalFileStorage.localFileExists(video.path)) {
          final thumbnailExists = video.thumbnailPath != null &&
              await LocalFileStorage.localFileExists(video.thumbnailPath!);
          if (thumbnailExists) {
            existing.add(video);
          } else {
            final thumbnailPath = await _createThumbnail(video.path);
            existing.add(video.withThumbnailPath(thumbnailPath));
            libraryChanged =
                libraryChanged || thumbnailPath != video.thumbnailPath;
          }
        } else {
          libraryChanged = true;
        }
      }
      existing.sort(_newestFirst);
      if (libraryChanged || existing.length != videos.length) {
        await repository.saveVideos(existing);
      }
      return existing;
    } catch (e) {
      debugPrint('Error loading saved workout videos: $e');
      return [];
    }
  }

  Future<void> _saveVideos(List<SavedWorkoutVideo> videos) async {
    await (await _repository()).saveVideos(videos);
  }

  Future<String?> _createThumbnail(String videoPath) async {
    final targetPath = '$videoPath.thumbnail.jpg';
    try {
      if (await LocalFileStorage.localFileExists(targetPath)) {
        return targetPath;
      }
      return await VideoThumbnail.thumbnailFile(
        video: videoPath,
        thumbnailPath: targetPath,
        imageFormat: ImageFormat.JPEG,
        maxWidth: 280,
        timeMs: 0,
        quality: 85,
      );
    } catch (e) {
      debugPrint('Error creating saved workout thumbnail: $e');
      return null;
    }
  }

  static int _newestFirst(SavedWorkoutVideo a, SavedWorkoutVideo b) {
    return b.createdAt.compareTo(a.createdAt);
  }
}

class SavedWorkoutVideoFileNames {
  static const _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  const SavedWorkoutVideoFileNames._();

  static String fileName({
    required String? userName,
    required int calloutsCompleted,
    required DateTime savedAt,
  }) {
    final name = safeFileComponent(userName, fallback: 'Wrestler');
    final month = _months[savedAt.month - 1];
    final day = _two(savedAt.day);
    final year = savedAt.year.toString();
    final time = _time(savedAt);
    final calloutTotal = calloutsCompleted < 0 ? 0 : calloutsCompleted;

    return 'Snap_go_${name}_${calloutTotal}_callouts_'
        '${month}_${day}_${year}_$time.mp4';
  }

  static String safeFileComponent(String? value, {required String fallback}) {
    final sanitized = (value ?? '')
        .trim()
        .replaceAll(RegExp(r'[<>:"/\\|?*\x00-\x1F]+'), ' ')
        .replaceAll(RegExp(r'\s+'), '_')
        .replaceAll(RegExp(r'_+'), '_');

    return sanitized.isEmpty ? fallback : sanitized;
  }

  static String _time(DateTime date) {
    final isPm = date.hour >= 12;
    final hour = date.hour % 12 == 0 ? 12 : date.hour % 12;
    return '$hour-${_two(date.minute)}-${_two(date.second)}_'
        '${isPm ? 'PM' : 'AM'}';
  }

  static String _two(int value) => value.toString().padLeft(2, '0');
}
