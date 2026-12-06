import type { Grade } from './sm2';
import type { Word } from '../types/word';

export const SESSION_SIZE = 20;

export type ReviewSession = { queue: Word[]; reviewed: number };

export const createSession = (words: Word[]): ReviewSession => ({ queue: words, reviewed: 0 });

export const currentCard = (s: ReviewSession): Word | null => s.queue[0] ?? null;

/** Pops the current card; a failed card goes back to the end of the queue until it is passed. */
export function answer(s: ReviewSession, grade: Grade): ReviewSession {
  const [card, ...rest] = s.queue;
  if (!card) return s;
  if (grade === 'again') return { queue: [...rest, card], reviewed: s.reviewed };
  return { queue: rest, reviewed: s.reviewed + 1 };
}
