import { openDatabaseAsync } from 'expo-sqlite';
import React, { createContext, useContext, useEffect, useState } from 'react';
import { ActivityIndicator, View } from 'react-native';
import { migrate } from '../db/migrations';
import type { Db } from '../db/types';
import { WordRepository } from '../db/wordRepository';
import { expoAudioFiles } from '../services/audioFiles';
import type { AudioFiles } from '../services/voiceNotes';
import { expoNotifier } from '../services/notifier';
import { syncReminders, type ReminderSettings } from '../services/reminders';
import type { Settings } from '../types/word';

type Ctx = {
  repo: WordRepository;
  files: AudioFiles;
  settings: Settings;
  updateSettings: (s: Settings) => Promise<void>;
  reminder: ReminderSettings;
  /** Persists reminder settings and reschedules. Returns true if notification permission was denied. */
  updateReminder: (r: ReminderSettings) => Promise<boolean>;
  /** Reschedules reminders from the current due dates (app open, end of a review session). */
  refreshReminders: () => Promise<void>;
};

const AppContext = createContext<Ctx | null>(null);

export function AppProvider({ children }: { children: React.ReactNode }) {
  const [ctx, setCtx] = useState<{ repo: WordRepository; settings: Settings; reminder: ReminderSettings } | null>(null);

  useEffect(() => {
    (async () => {
      const sqlite = await openDatabaseAsync('omnilang.db');
      const db: Db = {
        execAsync: (sql) => sqlite.execAsync(sql),
        runAsync: (sql, params = []) => sqlite.runAsync(sql, params),
        getAllAsync: (sql, params = []) => sqlite.getAllAsync(sql, params),
        getFirstAsync: (sql, params = []) => sqlite.getFirstAsync(sql, params),
      };
      await db.execAsync('PRAGMA foreign_keys = ON');
      await migrate(db);
      const repo = new WordRepository(db);
      const reminder = await repo.getReminderSettings();
      setCtx({ repo, settings: await repo.getSettings(), reminder });
      syncReminders(reminder, expoNotifier, (ts) => repo.countDueBy(ts)).catch(() => {});
    })();
  }, []);

  if (!ctx) {
    return (
      <View style={{ flex: 1, justifyContent: 'center' }}>
        <ActivityIndicator />
      </View>
    );
  }
  const updateSettings = async (settings: Settings) => {
    await ctx.repo.saveSettings(settings);
    setCtx({ ...ctx, settings });
  };
  const refreshReminders = async () => {
    await syncReminders(ctx.reminder, expoNotifier, (ts) => ctx.repo.countDueBy(ts)).catch(() => {});
  };
  const updateReminder = async (reminder: ReminderSettings) => {
    await ctx.repo.saveReminderSettings(reminder);
    setCtx({ ...ctx, reminder });
    const r = await syncReminders(reminder, expoNotifier, (ts) => ctx.repo.countDueBy(ts));
    if (r.permissionDenied) {
      const off = { ...reminder, enabled: false };
      await ctx.repo.saveReminderSettings(off);
      setCtx({ ...ctx, reminder: off });
    }
    return r.permissionDenied;
  };
  return (
    <AppContext.Provider value={{ ...ctx, files: expoAudioFiles, updateSettings, updateReminder, refreshReminders }}>{children}
    </AppContext.Provider>
  );
}

export function useApp(): Ctx {
  const c = useContext(AppContext);
  if (!c) throw new Error('useApp outside AppProvider');
  return c;
}
