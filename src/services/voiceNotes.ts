import type { WordRepository } from '../db/wordRepository';
import type { VoiceNote, Word } from '../types/word';

/** File operations on the app's private voice-notes directory (mockable in tests). */
export interface AudioFiles {
  /** Moves a freshly recorded file (temp uri) into the voice-notes directory under `fileName`. */
  importRecording(tempUri: string, fileName: string): Promise<void>;
  uriFor(fileName: string): string;
  /** Removes the file; a missing file is not an error. */
  remove(fileName: string): Promise<void>;
}

export async function saveRecording(
  repo: WordRepository,
  files: AudioFiles,
  wordId: number,
  tempUri: string,
  durationMs: number,
  now: number = Date.now(),
  exampleIndex?: number,
): Promise<VoiceNote> {
  const file =
    exampleIndex === undefined ? `note-${wordId}-${now}.m4a` : `shadow-${wordId}-${exampleIndex}-${now}.m4a`;
  await files.importRecording(tempUri, file);
  try {
    return await repo.addVoiceNote({ wordId, file, durationMs, exampleIndex });
  } catch (e) {
    await files.remove(file); // don't leave an orphan file if the row couldn't be saved
    throw e;
  }
}

export async function removeNote(repo: WordRepository, files: AudioFiles, note: VoiceNote): Promise<void> {
  await files.remove(note.file);
  await repo.deleteVoiceNote(note.id);
}

/** Deletes the word with its voice notes and shadowing takes (rows and files). */
export async function removeWordWithNotes(repo: WordRepository, files: AudioFiles, word: Word): Promise<void> {
  for (const file of await repo.listAllVoiceFiles(word.id)) await files.remove(file);
  await repo.delete(word.id);
}
