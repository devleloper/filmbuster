/// A one-off message for the viewer.
enum PlayerNotice { sourceStopped, playerStuck, previousQualityKept }

/// What playback waits for while the video stands still.
enum PlayerWait { fileReady, network }

/// Fine-grained loading stages displayed while a film opens.
enum PlayerLoadingStage { initial, connecting, preparing, buffering, ready }
