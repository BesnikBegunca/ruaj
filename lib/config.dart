/// Versioni personal me YouTube ndërtohet me: --dart-define=RUAJ_YOUTUBE=true
/// Pa këtë (parazgjedhja) ndërtohet versioni për App Store / Google Play:
/// muzika futet nga Files/iCloud ose nga lidhje direkte skedarësh.
const bool kYoutube = bool.fromEnvironment('RUAJ_YOUTUBE', defaultValue: false);

/// Prapashtesat e skedarëve audio/video që pranohen.
const kAudioExtensions = ['mp3', 'm4a', 'aac', 'wav', 'flac', 'ogg', 'opus', 'mp4', 'm4b', 'aiff', 'alac', 'wma'];
