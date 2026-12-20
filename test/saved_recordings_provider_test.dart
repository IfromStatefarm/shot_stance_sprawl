import 'package:flutter_test/flutter_test.dart';
import 'package:shot_stance_sprawl/features/recordings/saved_recordings_provider.dart';

void main() {
  test('saved videos persist their first-frame thumbnail path', () {
    final video = SavedWorkoutVideo(
      id: 'video-1',
      path: '/recordings/video.mp4',
      createdAt: DateTime(2026, 6, 13, 12, 24),
      durationSeconds: 60,
      calloutsCompleted: 11,
      thumbnailPath: '/recordings/video.mp4.thumbnail.jpg',
    );

    final restored = SavedWorkoutVideo.fromMap(video.toMap());

    expect(restored.thumbnailPath, video.thumbnailPath);
    expect(restored.path, video.path);
  });

  test('saved videos without thumbnails remain backwards compatible', () {
    final restored = SavedWorkoutVideo.fromMap(const {
      'id': 'legacy-video',
      'path': '/recordings/legacy.mp4',
      'createdAt': '2026-06-13T12:24:00.000',
      'durationSeconds': 60,
      'calloutsCompleted': 11,
    });

    expect(restored.thumbnailPath, isNull);
  });

  test('saved video title follows the current file name', () {
    final original = SavedWorkoutVideo(
      id: 'video-1',
      path: r'C:\recordings\Morning_review.mp4',
      createdAt: DateTime(2026, 6, 13, 12, 24),
      durationSeconds: 60,
      calloutsCompleted: 11,
    );
    final renamed = SavedWorkoutVideo(
      id: original.id,
      path: '/recordings/State-finals-review.mp4',
      createdAt: original.createdAt,
      durationSeconds: original.durationSeconds,
      calloutsCompleted: original.calloutsCompleted,
    );

    expect(original.fileName, 'Morning_review.mp4');
    expect(renamed.fileName, 'State-finals-review.mp4');
  });

  test('review video file names include user, callouts, date, and time', () {
    final name = SavedWorkoutVideoFileNames.fileName(
      userName: 'Jordan Smith',
      calloutsCompleted: 17,
      savedAt: DateTime(2026, 4, 5, 20, 8, 30),
    );

    expect(name, 'Snap_go_Jordan_Smith_17_callouts_Apr_05_2026_8-08-30_PM.mp4');
  });

  test('review video file names sanitize missing or unsafe names', () {
    final name = SavedWorkoutVideoFileNames.fileName(
      userName: 'Team: A/B',
      calloutsCompleted: -4,
      savedAt: DateTime(2026, 12, 1, 0, 3, 2),
    );

    expect(name, 'Snap_go_Team_A_B_0_callouts_Dec_01_2026_12-03-02_AM.mp4');
  });
}
