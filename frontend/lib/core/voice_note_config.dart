import 'package:record/record.dart';

/// Voice notes are speech, not music: mono AAC at 48kbps is clear for a
/// voice and roughly a third the size of `record`'s default (stereo,
/// 128kbps) - about 360KB per minute instead of ~960KB.
const voiceNoteRecordConfig = RecordConfig(
  encoder: AudioEncoder.aacLc,
  bitRate: 48000,
  numChannels: 1,
);
