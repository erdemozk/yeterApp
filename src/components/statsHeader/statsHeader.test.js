import React from 'react';
import { Text, TouchableOpacity } from 'react-native';
import renderer, { act } from 'react-test-renderer';
import StatsHeader from './index';
import { t } from 'utils';

const zero = {
  total: 0,
  byKeyword: 0,
  byML: 0,
  bySample: 0,
  reported: 0,
  wordCount: 19,
};
const counted = {
  total: 12,
  byKeyword: 7,
  byML: 3,
  bySample: 2,
  reported: 0,
  wordCount: 19,
};

let tree;

const render = (stats, onReset = jest.fn()) => {
  act(() => {
    tree = renderer.create(<StatsHeader stats={stats} onReset={onReset} />);
  });
  return tree.root
    .findAllByType(Text)
    .map(node => [node.props.children].flat().join(''));
};

const longPress = () =>
  tree.root.findByType(TouchableOpacity).props.onLongPress;

const times = (texts, value) => texts.filter(text => text === value).length;

afterEach(() => act(() => tree.unmount()));

test('an unknown total shows the blocked words, not a zero', () => {
  const texts = render(zero);

  // Once in the hero and once in the collapsed row.
  expect(times(texts, '19')).toBe(2);
  expect(times(texts, t('stats.wordsLabel'))).toBe(2);
  expect(times(texts, t('stats.aiFilter'))).toBe(2);
  expect(times(texts, t('stats.wordsSubtitle'))).toBe(1);
  expect(texts).not.toContain('0');
  expect(texts).not.toContain(t('stats.label'));
  expect(texts).not.toContain(t('stats.byKeyword', { count: 0 }));
  expect(texts).not.toContain(t('stats.reported', { count: 0 }));
  expect(longPress()).toBeUndefined();
});

test('a known total shows the counters and can be reset', () => {
  const onReset = jest.fn();
  const texts = render(counted, onReset);

  expect(times(texts, '12')).toBe(2);
  expect(times(texts, t('stats.label'))).toBe(2);
  expect(texts).toEqual(
    expect.arrayContaining([
      t('stats.subtitle'),
      t('stats.byKeyword', { count: 7 }),
      t('stats.byAI', { count: 3 }),
      t('stats.bySample', { count: 2 }),
      '7',
      '3',
      '2',
    ]),
  );
  expect(texts).not.toContain(t('stats.wordsLabel'));
  expect(texts).not.toContain(t('stats.aiFilter'));
  longPress()();
  expect(onReset).toHaveBeenCalledTimes(1);
});

test('taught spam is shown in both states', () => {
  const chip = t('stats.reported', { count: 4 });

  expect(render({ ...zero, reported: 4 })).toContain(chip);
  act(() => tree.unmount());
  expect(render({ ...counted, reported: 4 })).toContain(chip);
});

test('nothing is counted before the stats have loaded', () => {
  const texts = render(null);

  expect(texts.join(' ')).not.toMatch(/\d/);
  expect(texts).not.toContain(t('stats.label'));
  expect(longPress()).toBeUndefined();
});
