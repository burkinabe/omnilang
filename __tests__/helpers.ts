import { DatabaseSync } from 'node:sqlite';
import type { Db } from '../src/db/types';

/** In-memory SQLite (Node's built-in) exposing the same async interface as expo-sqlite. */
export function createTestDb(): Db {
  const sqlite = new DatabaseSync(':memory:');
  sqlite.exec('PRAGMA foreign_keys = ON');
  return {
    async execAsync(sql) { sqlite.exec(sql); },
    async runAsync(sql, params = []) {
      const r = sqlite.prepare(sql).run(...params);
      return { lastInsertRowId: Number(r.lastInsertRowid), changes: Number(r.changes) };
    },
    async getAllAsync<T>(sql: string, params: (string | number | null)[] = []) {
      return sqlite.prepare(sql).all(...params) as T[];
    },
    async getFirstAsync<T>(sql: string, params: (string | number | null)[] = []) {
      return (sqlite.prepare(sql).get(...params) as T | undefined) ?? null;
    },
  };
}

export const entry = (term = 'كتاب') => ({
  term,
  translation: 'livre',
  transliteration: 'kitāb',
  context: 'Nom courant, registre neutre.',
  examples: [{ text: 'هذا كتاب', translation: 'Ceci est un livre' }],
});

export function fakeFiles() {
  const store = new Set<string>();
  return {
    store,
    importRecording: async (_tmp: string, name: string) => { store.add(name); },
    uriFor: (name: string) => `file:///voice-notes/${name}`,
    remove: async (name: string) => { store.delete(name); },
  };
}
