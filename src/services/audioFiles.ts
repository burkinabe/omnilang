import { Directory, File, Paths } from 'expo-file-system';
import type { AudioFiles } from './voiceNotes';

const dir = () => new Directory(Paths.document, 'voice-notes');

export const expoAudioFiles: AudioFiles = {
  async importRecording(tempUri, fileName) {
    const d = dir();
    d.create({ intermediates: true, idempotent: true });
    new File(tempUri).move(new File(d, fileName));
  },
  uriFor: (fileName) => new File(dir(), fileName).uri,
  async remove(fileName) {
    const f = new File(dir(), fileName);
    if (f.exists) f.delete();
  },
};
