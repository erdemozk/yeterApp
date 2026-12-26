import React from 'react';
import { Alert, AppState, NativeModules, TextInput } from 'react-native';
import renderer, { act } from 'react-test-renderer';
import { Notifier } from 'react-native-notifier';
import Home from './index';
import { defaultList, retiredDefaults, DEFAULTS_VERSION } from '_constants';
import { LinkRow, SegmentedControl, StatsHeader, WordItem } from 'components';
import { t } from 'utils';

jest.mock('react-native-notifier', () => ({
  Notifier: { showNotification: jest.fn() },
  NotifierComponents: { Alert: 'Alert' },
}));

jest.mock('@react-navigation/native', () => ({
  useFocusEffect: effect => require('react').useEffect(effect, [effect]),
}));

const native = NativeModules.YeterNative;
const navigation = { navigate: jest.fn() };

// What the native side has stored.
let stored;
let tree;

const deferred = () => {
  let resolve;
  const promise = new Promise(done => (resolve = done));
  return { promise, resolve };
};

const renderHome = () =>
  act(async () => {
    tree = renderer.create(<Home navigation={navigation} />);
  });

// The test renderer knows a React.memo component by its inner function.
const findMemo = component => tree.root.findAllByType(component.type);

const shownWords = () => findMemo(WordItem).map(node => node.props.word);

const openTab = key =>
  act(async () => findMemo(SegmentedControl)[0].props.onChange(key));

const search = text =>
  act(async () => tree.root.findByType(TextInput).props.onChangeText(text));

const button = label =>
  tree.root.find(
    node =>
      node.props.accessibilityLabel === label &&
      typeof node.props.onPress === 'function',
  );

const press = label => act(async () => button(label).props.onPress());

const longPress = label => act(async () => button(label).props.onLongPress());

const selectAllBox = () =>
  tree.root.find(
    node =>
      node.props.accessibilityLabel === t('select.all') &&
      typeof node.props.onPress === 'function',
  );

// Answers the last Alert.alert with its destructive button.
const confirm = () =>
  act(async () => {
    const buttons = Alert.alert.mock.calls.at(-1)[2];
    await buttons.find(item => item.style === 'destructive').onPress();
  });

const addWord = async (text, label = t('home.addWordTitle')) => {
  await press(label);
  await act(async () => Alert.prompt.mock.calls.at(-1)[2](text));
};

const notifications = () =>
  Notifier.showNotification.mock.calls.map(([{ title }]) => title);

beforeEach(() => {
  jest.clearAllMocks();
  jest.spyOn(Alert, 'alert').mockImplementation(() => {});
  jest.spyOn(Alert, 'prompt').mockImplementation(() => {});

  stored = { block: ['bahis', 'casino'], allow: ['kargo'] };
  const add = key => async word => {
    if (!stored[key].includes(word)) {
      stored[key] = [...stored[key], word];
    }
    return stored[key];
  };
  const remove = key => async words => {
    stored[key] = stored[key].filter(word => ![words].flat().includes(word));
    return stored[key];
  };
  native.seedDefaults.mockImplementation(async () => ({
    words: stored.block,
    removed: [],
  }));
  native.getWords.mockImplementation(async () => stored.block);
  native.addWord.mockImplementation(add('block'));
  native.removeWord.mockImplementation(remove('block'));
  native.removeWords.mockImplementation(remove('block'));
  native.getAllowWords.mockImplementation(async () => stored.allow);
  native.addAllowWord.mockImplementation(add('allow'));
  native.removeAllowWord.mockImplementation(remove('allow'));
  native.removeAllowWords.mockImplementation(remove('allow'));
});

afterEach(() => act(async () => tree.unmount()));

describe('seeding', () => {
  test('runs once, before the first load', async () => {
    const seed = deferred();
    native.seedDefaults.mockReturnValue(seed.promise);
    await renderHome();
    expect(native.getWords).not.toHaveBeenCalled();
    expect(native.getStats).not.toHaveBeenCalled();

    await act(async () => seed.resolve({ words: stored.block, removed: [] }));
    await openTab('allow');
    await openTab('block');

    expect(native.seedDefaults.mock.calls).toEqual([
      [defaultList, retiredDefaults, DEFAULTS_VERSION],
    ]);
    expect(shownWords()).toEqual(['bahis', 'casino']);
    expect(notifications()).toEqual([]);
  });

  test('an emptied blocklist stays empty', async () => {
    stored.block = ['bahis'];
    await renderHome();
    await press('bahis');
    await confirm();
    await openTab('allow');
    await openTab('block');

    expect(shownWords()).toEqual([]);
    expect(native.seedDefaults).toHaveBeenCalledTimes(1);
    expect(native.addWords).not.toHaveBeenCalled();
    expect(native.addWord).not.toHaveBeenCalled();
  });

  test('says which retired words were removed', async () => {
    native.seedDefaults.mockResolvedValue({
      words: stored.block,
      removed: ['bet', 'free'],
    });
    await renderHome();

    expect(Notifier.showNotification).toHaveBeenCalledTimes(1);
    expect(Notifier.showNotification.mock.calls[0][0]).toMatchObject({
      title: t('home.defaultsUpdated'),
      description: t('home.defaultsUpdatedDetail', { words: 'bet, free' }),
    });
  });

  test('the list still loads when seeding fails', async () => {
    native.seedDefaults.mockRejectedValue(new Error('no storage'));
    await renderHome();

    expect(notifications()).toEqual([t('home.initFailed')]);
    expect(shownWords()).toEqual(['bahis', 'casino']);
  });
});

describe('switching tabs', () => {
  test('a late blocklist load does not show under Allowed', async () => {
    const load = deferred();
    native.getWords.mockReturnValue(load.promise);
    await renderHome();
    await openTab('allow');
    expect(shownWords()).toEqual(['kargo']);

    await act(async () => load.resolve(['bahis']));

    expect(shownWords()).toEqual(['kargo']);
  });

  test('blocked words are not shown while the allowlist loads', async () => {
    const load = deferred();
    native.getAllowWords.mockReturnValue(load.promise);
    await renderHome();
    await openTab('allow');
    expect(shownWords()).toEqual([]);

    await act(async () => load.resolve(['kargo']));
    expect(shownWords()).toEqual(['kargo']);
  });

  test('a late add does not show under the other tab', async () => {
    const add = deferred();
    native.addWord.mockReturnValue(add.promise);
    await renderHome();
    await press(t('home.addWordTitle'));
    // Not awaited: the native call is still running when the tab changes.
    act(() => {
      Alert.prompt.mock.calls.at(-1)[2]('slotlar');
    });
    await openTab('allow');
    await act(async () => add.resolve(['bahis', 'casino', 'slotlar']));

    expect(shownWords()).toEqual(['kargo']);
    expect(notifications()).toEqual([t('home.wordAdded', { word: 'slotlar' })]);
  });

  test('a late delete does not show under the other tab', async () => {
    const removal = deferred();
    native.removeWord.mockReturnValue(removal.promise);
    await renderHome();
    await press('bahis');
    act(() => {
      Alert.alert.mock.calls.at(-1)[2][1].onPress();
    });
    await openTab('allow');
    await act(async () => removal.resolve(['casino']));

    expect(shownWords()).toEqual(['kargo']);
  });

  test('a late bulk delete keeps the selection made in the other tab', async () => {
    const removal = deferred();
    native.removeWords.mockReturnValue(removal.promise);
    await renderHome();
    await longPress('bahis');
    await press(t('common.delete'));
    act(() => {
      Alert.alert.mock.calls.at(-1)[2][1].onPress();
    });
    await openTab('allow');
    await longPress('kargo');
    await act(async () => removal.resolve(['casino']));

    expect(shownWords()).toEqual(['kargo']);
    expect(button('kargo').props.accessibilityState).toEqual({ checked: true });
  });
});

describe('adding a word', () => {
  test('rejects words shorter than two characters', async () => {
    await renderHome();
    // "İ".toLowerCase() alone is two code units long.
    for (const text of ['', '  ', ' a ', 'İ', '__', 'a_', undefined]) {
      Notifier.showNotification.mockClear();
      await addWord(text);
      expect(notifications()).toEqual([t('home.wordTooShort')]);
    }
    expect(native.addWord).not.toHaveBeenCalled();
  });

  test('trims, and stores İ as a plain i', async () => {
    await renderHome();
    await addWord('  İSTEKBET ');

    expect(native.addWord.mock.calls).toEqual([['istekbet']]);
    expect(shownWords()).toEqual(['bahis', 'casino', 'istekbet']);
    expect(notifications()).toEqual([
      t('home.wordAdded', { word: 'istekbet' }),
    ]);
  });

  test('names the listed word when the native side finds a duplicate', async () => {
    stored.block = ['çekiliş'];
    native.addWord.mockImplementation(async () => stored.block);
    await renderHome();
    await addWord('cekilis');

    expect(notifications()).toEqual([
      t('home.wordExists', { word: 'çekiliş' }),
    ]);
  });

  test('goes to the allowlist on the Allowed tab', async () => {
    await renderHome();
    await openTab('allow');
    await addWord('Banka', t('home.addAllowWordTitle'));

    expect(native.addAllowWord.mock.calls).toEqual([['banka']]);
    expect(native.addWord).not.toHaveBeenCalled();
    expect(shownWords()).toEqual(['kargo', 'banka']);
  });
});

test('search ignores case and Turkish accents', async () => {
  stored.block = ['çekiliş', 'bahis', 'casino'];
  await renderHome();

  await search('cekilis');
  expect(shownWords()).toEqual(['çekiliş']);
  await search('BAHİS');
  expect(shownWords()).toEqual(['bahis']);
  await search('');
  expect(shownWords()).toEqual(['çekiliş', 'bahis', 'casino']);
});

describe('select mode', () => {
  test('select all under a filter deletes only the visible words', async () => {
    stored.block = ['bahis', 'norabahis', 'casino', 'vegas'];
    await renderHome();
    await search('bahis');
    await longPress('bahis');
    expect(selectAllBox().props.accessibilityState).toEqual({ checked: false });

    await act(async () => selectAllBox().props.onPress());
    expect(selectAllBox().props.accessibilityState).toEqual({ checked: true });
    await press(t('common.delete'));
    await confirm();

    expect(native.removeWords.mock.calls).toEqual([[['bahis', 'norabahis']]]);
    expect(stored.block).toEqual(['casino', 'vegas']);
  });

  test('deletes exactly the toggled words', async () => {
    stored.block = ['bahis', 'casino', 'vegas'];
    await renderHome();
    await longPress('bahis');
    await press('vegas');
    await press('bahis');
    await press(t('common.delete'));
    await confirm();

    expect(native.removeWords.mock.calls).toEqual([[['vegas']]]);
    expect(shownWords()).toEqual(['bahis', 'casino']);
  });

  test('delete is disabled when nothing is selected', async () => {
    await renderHome();
    await longPress('bahis');
    expect(button(t('common.delete')).props.disabled).toBe(false);

    await press('bahis');
    expect(button(t('common.delete')).props.disabled).toBe(true);
  });

  test('leaving select mode clears the selection', async () => {
    await renderHome();
    await longPress('bahis');
    await press(t('select.close'));
    await longPress('casino');

    expect(button('bahis').props.accessibilityState).toEqual({
      checked: false,
    });
    expect(button('casino').props.accessibilityState).toEqual({
      checked: true,
    });
  });
});

describe('stats', () => {
  test('refresh after adding, deleting and returning to the app', async () => {
    const listen = jest.spyOn(AppState, 'addEventListener');
    await renderHome();
    expect(native.getStats).toHaveBeenCalledTimes(1);
    await addWord('slotlar');
    expect(native.getStats).toHaveBeenCalledTimes(2);
    await press('slotlar');
    await confirm();
    expect(native.getStats).toHaveBeenCalledTimes(3);
    await longPress('bahis');
    await press(t('common.delete'));
    await confirm();
    expect(native.getStats).toHaveBeenCalledTimes(4);

    const onChange = listen.mock.calls.find(([type]) => type === 'change')[1];
    await act(async () => onChange('background'));
    expect(native.getStats).toHaveBeenCalledTimes(4);
    await act(async () => onChange('active'));
    expect(native.getStats).toHaveBeenCalledTimes(5);
  });

  test('are passed to the header once loaded', async () => {
    const stats = { total: 0, reported: 0, wordCount: 2 };
    const load = deferred();
    native.getStats.mockReturnValueOnce(load.promise);
    await renderHome();
    expect(findMemo(StatsHeader)[0].props.stats).toBeNull();

    await act(async () => load.resolve(stats));
    expect(findMemo(StatsHeader)[0].props.stats).toBe(stats);
  });
});

test('the test row opens the Tester screen', async () => {
  await renderHome();
  expect(tree.root.findByType(LinkRow).props.label).toBe(t('home.testMessage'));
  await press(t('home.testMessage'));

  expect(navigation.navigate.mock.calls).toEqual([['Tester']]);
});
