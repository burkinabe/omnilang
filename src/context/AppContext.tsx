import { openDatabaseAsync } from 'expo-sqlite';
import React, { createContext, useContext, useEffect, useState } from 'react';
import { ActivityIndicator, View } from 'react-native';
import { migrate } from '../db/migrations';
import type { Db } from '../db/types';
import { WordRepository } from '../db/wordRepository';
import type { Settings } from '../types/word';

type Ctx = {
  repo: WordRepository;
  settings: Settings;
  updateSettings: (s: Settings) => Promise<void>;
};

const AppContext = createContext<Ctx | null>(null);

export function AppProvider({ children }: { children: React.ReactNode }) {
  const [ctx, setCtx] = useState<{ repo: WordRepository; settings: Settings } | null>(null);

  useEffect(() => {
    (async () => {
      const sqlite = await openDatabaseAsync('omnilang.db');
      const db: Db = {
        execAsync: (sql) => sqlite.execAsync(sql),
        runAsync: (sql, params = []) => sqlite.runAsync(sql, params),
        getAllAsync: (sql, params = []) => sqlite.getAllAsync(sql, params),
        getFirstAsync: (sql, params = []) => sqlite.getFirstAsync(sql, params),
      };
      await migrate(db);
      const repo = new WordRepository(db);
      setCtx({ repo, settings: await repo.getSettings() });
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
    setCtx({ repo: ctx.repo, settings });
  };
  return <AppContext.Provider value={{ ...ctx, updateSettings }}>{children}</AppContext.Provider>;
}

export function useApp(): Ctx {
  const c = useContext(AppContext);
  if (!c) throw new Error('useApp outside AppProvider');
  return c;
}
