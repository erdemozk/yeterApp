/* eslint-env jest */
import { NativeModules } from 'react-native';

jest.mock('@react-native-async-storage/async-storage', () =>
  require('@react-native-async-storage/async-storage/jest/async-storage-mock'),
);

jest.mock('react-native-vector-icons/MaterialCommunityIcons', () => 'Icon');

// Every method the native module exposes (ios/YeterNative.m). Tests override
// the resolved values they care about.
const stats = {
  total: 0,
  byKeyword: 0,
  byML: 0,
  bySample: 0,
  reported: 0,
  wordCount: 0,
};
NativeModules.YeterNative = {
  getWords: jest.fn(async () => []),
  addWord: jest.fn(async word => [word]),
  addWords: jest.fn(async words => words),
  removeWord: jest.fn(async () => []),
  removeWords: jest.fn(async () => []),
  getAllowWords: jest.fn(async () => []),
  addAllowWord: jest.fn(async word => [word]),
  addAllowWords: jest.fn(async words => words),
  removeAllowWord: jest.fn(async () => []),
  removeAllowWords: jest.fn(async () => []),
  seedDefaults: jest.fn(async words => ({ words, removed: [] })),
  getStats: jest.fn(async () => stats),
  resetStats: jest.fn(async () => stats),
  classifyMessage: jest.fn(async () => ({
    isJunk: false,
    reason: 'none',
    match: null,
    score: null,
  })),
  addSample: jest.fn(async (text, label) => [{ text, label }]),
  getSamples: jest.fn(async () => []),
  clearSamples: jest.fn(async () => []),
};
