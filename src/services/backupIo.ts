import * as DocumentPicker from 'expo-document-picker';
import { File, Paths } from 'expo-file-system';
import * as Sharing from 'expo-sharing';
import type { WordRepository } from '../db/wordRepository';
import { buildBackup, importBackup, type ImportResult } from './backup';

/** Writes the backup to the cache and opens the system share sheet. Returns false if sharing is unavailable. */
export async function exportAndShare(repo: WordRepository): Promise<boolean> {
  const stamp = new Date().toISOString().slice(0, 10);
  const file = new File(Paths.cache, `omnilang-backup-${stamp}.json`);
  file.create({ overwrite: true });
  file.write(JSON.stringify(await buildBackup(repo), null, 2));
  if (!(await Sharing.isAvailableAsync())) return false;
  await Sharing.shareAsync(file.uri, { mimeType: 'application/json', dialogTitle: 'Sauvegarde Omnilang' });
  return true;
}

/** Lets the user pick a backup file and merges it. Returns null if the picker was cancelled. */
export async function pickAndImport(repo: WordRepository): Promise<ImportResult | null> {
  const res = await DocumentPicker.getDocumentAsync({ type: ['application/json', 'text/plain', '*/*'], copyToCacheDirectory: true });
  if (res.canceled || !res.assets[0]) return null;
  const text = await new File(res.assets[0].uri).text();
  return importBackup(repo, text);
}
