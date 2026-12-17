import 'package:lume/services/logging_service.dart';
import 'package:lume/services/media_session/media_session_service.dart';
import 'package:lume/services/media_session/platform_media_session_service.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'media_session_provider.g.dart';

/// The OS media session (docs/05, OS media controls). Tests swap in a fake.
@Riverpod(keepAlive: true)
MediaSessionService mediaSessionService(Ref ref) {
  final service = PlatformMediaSessionService(
    log: ref.watch(loggingServiceProvider),
  );
  ref.onDispose(service.dispose);
  return service;
}
