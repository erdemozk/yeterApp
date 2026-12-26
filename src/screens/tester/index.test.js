import React from 'react';
import renderer, { act } from 'react-test-renderer';
import {
  Alert,
  NativeModules,
  Share,
  TextInput,
  TouchableOpacity,
} from 'react-native';
import { Notifier } from 'react-native-notifier';
import { t } from 'utils';
import Tester from './index';
import describeResult from './describeResult';

const { YeterNative } = NativeModules;
const MESSAGE = 'example message';
const SPAM = { text: 'first', label: 'positive' };
const HAM = { text: 'second', label: 'negative' };

const verdict = (reason, extra) => ({
  isJunk: false,
  reason,
  match: null,
  score: null,
  ...extra,
});

let tree;
let navigation;
let alert;
let share;
let notify;

const mount = async () => {
  navigation = { goBack: jest.fn() };
  await act(async () => {
    tree = renderer.create(<Tester navigation={navigation} />);
  });
};
const shown = () => JSON.stringify(tree.toJSON());
const buttons = label =>
  tree.root
    .findAllByType(TouchableOpacity)
    .filter(
      node =>
        node.props.accessibilityLabel === label ||
        node.findAll(child => child.props.children === label).length > 0,
    );
const press = label => act(async () => buttons(label)[0].props.onPress());
const type = value =>
  act(async () => tree.root.findByType(TextInput).props.onChangeText(value));
// Presses a button of the confirmation that was opened last.
const confirm = label => {
  const options = alert.mock.calls[alert.mock.calls.length - 1][2];
  return act(async () =>
    options.find(option => option.text === label).onPress?.(),
  );
};
const notified = () => notify.mock.calls.map(([options]) => options);
const deferred = () => {
  let settle;
  const promise = new Promise((resolve, reject) => {
    settle = { resolve, reject };
  });
  return { promise, ...settle };
};

beforeEach(() => {
  jest.clearAllMocks();
  alert = jest.spyOn(Alert, 'alert').mockImplementation(() => {});
  share = jest
    .spyOn(Share, 'share')
    .mockResolvedValue({ action: Share.sharedAction });
  notify = jest.spyOn(Notifier, 'showNotification').mockReturnValue(undefined);
});

afterEach(async () => {
  await act(async () => tree?.unmount());
  tree = undefined;
  alert.mockRestore();
  share.mockRestore();
  notify.mockRestore();
});

describe('describeResult', () => {
  test.each([
    [
      verdict('allowWord', { match: 'kargo' }),
      t('tester.reasonAllowWord', { word: 'kargo' }),
    ],
    [verdict('userHam'), t('tester.reasonUserHam')],
    [
      verdict('keyword', { isJunk: true, match: 'bahis' }),
      t('tester.reasonKeyword', { word: 'bahis' }),
    ],
    [verdict('userSpam', { isJunk: true }), t('tester.reasonUserSpam')],
    [
      verdict('model', { isJunk: true, score: 0.876 }),
      t('tester.reasonModel', { percent: 88 }),
    ],
    [
      verdict('none', { score: 0.124 }),
      t('tester.reasonNoneScore', { percent: 12 }),
    ],
    [
      verdict('none', { score: 0 }),
      t('tester.reasonNoneScore', { percent: 0 }),
    ],
    [verdict('none'), t('tester.reasonNone')],
  ])('%j', (answer, text) => {
    expect(describeResult(answer)).toBe(text);
    expect(text).not.toMatch(/[{}]|null|undefined/);
  });
});

describe('testing a message', () => {
  test('the button is disabled for blank input', async () => {
    await mount();
    expect(buttons(t('tester.check'))[0].props.disabled).toBe(true);
    await type(' \n ');
    expect(buttons(t('tester.check'))[0].props.disabled).toBe(true);
    await type(MESSAGE);
    expect(buttons(t('tester.check'))[0].props.disabled).toBe(false);
  });

  test('shows where the message goes and why', async () => {
    await mount();
    await type(MESSAGE);
    YeterNative.classifyMessage.mockResolvedValueOnce(
      verdict('keyword', { isJunk: true, match: 'bahis' }),
    );
    await press(t('tester.check'));
    expect(YeterNative.classifyMessage).toHaveBeenCalledWith(MESSAGE);
    expect(shown()).toContain(t('tester.junk'));
    expect(shown()).toContain(t('tester.reasonKeyword', { word: 'bahis' }));
    expect(shown()).not.toContain(t('tester.allow'));

    YeterNative.classifyMessage.mockResolvedValueOnce(
      verdict('none', { score: 0.2 }),
    );
    await press(t('tester.check'));
    expect(shown()).toContain(t('tester.allow'));
    expect(shown()).not.toContain(t('tester.junk'));
  });

  test('editing the text clears the result', async () => {
    await mount();
    await type(MESSAGE);
    await press(t('tester.check'));
    expect(shown()).toContain(t('tester.allow'));
    await type(`${MESSAGE}!`);
    expect(shown()).not.toContain(t('tester.allow'));
    expect(shown()).not.toContain(t('tester.teachTitle'));
  });

  test('an answer for text that was edited since is ignored', async () => {
    const slow = deferred();
    await mount();
    await type(MESSAGE);
    YeterNative.classifyMessage.mockReturnValueOnce(slow.promise);
    await press(t('tester.check'));
    await type('something else');
    await act(async () => slow.resolve(verdict('userSpam', { isJunk: true })));
    expect(shown()).not.toContain(t('tester.junk'));
  });

  test('a slow answer or failure does not replace a newer answer', async () => {
    const slow = deferred();
    const failing = deferred();
    await mount();
    await type(MESSAGE);
    YeterNative.classifyMessage
      .mockReturnValueOnce(slow.promise)
      .mockReturnValueOnce(failing.promise)
      .mockResolvedValueOnce(verdict('userHam'));
    await press(t('tester.check'));
    await press(t('tester.check'));
    await press(t('tester.check'));
    await act(async () => {
      slow.resolve(verdict('userSpam', { isJunk: true }));
      failing.reject(new Error('late'));
    });
    expect(shown()).toContain(t('tester.reasonUserHam'));
    expect(shown()).not.toContain(t('tester.junk'));
    expect(notify).not.toHaveBeenCalled();
  });

  test('a failure is reported and leaves no result', async () => {
    await mount();
    await type(MESSAGE);
    await press(t('tester.check'));
    YeterNative.classifyMessage.mockRejectedValueOnce(new Error('boom'));
    await press(t('tester.check'));
    expect(notified()).toEqual([
      expect.objectContaining({
        title: t('tester.failed'),
        description: 'boom',
      }),
    ]);
    expect(shown()).not.toContain(t('tester.allow'));
  });

  test('the back button goes back', async () => {
    await mount();
    await press(t('tester.back'));
    expect(navigation.goBack).toHaveBeenCalledTimes(1);
  });
});

describe('teaching', () => {
  test.each([
    ['tester.markSpam', 'positive', 'userSpam', true],
    ['tester.markHam', 'negative', 'userHam', false],
  ])(
    '%s saves the message and tests again',
    async (key, label, reason, isJunk) => {
      await mount();
      await type(MESSAGE);
      await press(t('tester.check'));
      YeterNative.classifyMessage.mockResolvedValueOnce(
        verdict(reason, { isJunk }),
      );
      await press(t(key));
      expect(YeterNative.addSample).toHaveBeenCalledWith(MESSAGE, label);
      expect(YeterNative.classifyMessage).toHaveBeenCalledTimes(2);
      expect(shown()).toContain(describeResult(verdict(reason)));
      expect(shown()).toContain(t('tester.samples', { count: 1 }));
      expect(notified()[0].title).toBe(t('tester.saved'));
    },
  );

  test('does not test again when the text changed while saving', async () => {
    const saving = deferred();
    await mount();
    await type(MESSAGE);
    await press(t('tester.check'));
    YeterNative.addSample.mockReturnValueOnce(saving.promise);
    // Not awaited: the press only settles once saving does.
    act(() => {
      buttons(t('tester.markSpam'))[0].props.onPress();
    });
    await type('something else');
    await act(async () => saving.resolve([SPAM]));
    expect(YeterNative.classifyMessage).toHaveBeenCalledTimes(1);
    expect(shown()).toContain(t('tester.samples', { count: 1 }));
  });

  test('a failed save is reported and does not test again', async () => {
    await mount();
    await type(MESSAGE);
    await press(t('tester.check'));
    YeterNative.addSample.mockRejectedValueOnce(new Error('full'));
    await press(t('tester.markSpam'));
    expect(notified().map(n => n.title)).toEqual([t('tester.failed')]);
    expect(YeterNative.classifyMessage).toHaveBeenCalledTimes(1);
  });
});

describe('taught messages', () => {
  test('nothing to share or delete when there are none', async () => {
    await mount();
    expect(shown()).toContain(t('tester.samplesEmpty'));
    expect(shown()).toContain(t('tester.privacy'));
    expect(buttons(t('tester.share'))).toHaveLength(0);
    expect(buttons(t('tester.clear'))).toHaveLength(0);
  });

  test('shares only after confirmation, in the training data format', async () => {
    YeterNative.getSamples.mockResolvedValueOnce([{ ...SPAM, extra: 1 }, HAM]);
    await mount();
    expect(shown()).toContain(t('tester.samples', { count: 2 }));
    await press(t('tester.share'));
    expect(alert.mock.calls[0][1]).toBe(t('tester.shareConfirm'));
    await confirm(t('common.cancel'));
    expect(share).not.toHaveBeenCalled();

    await confirm(t('tester.share'));
    expect(share).toHaveBeenCalledTimes(1);
    expect(JSON.parse(share.mock.calls[0][0].message)).toEqual([SPAM, HAM]);
  });

  test('closing the share sheet is silent, a real failure is not', async () => {
    YeterNative.getSamples.mockResolvedValueOnce([SPAM]);
    await mount();
    await press(t('tester.share'));
    share.mockResolvedValueOnce({ action: Share.dismissedAction });
    await confirm(t('tester.share'));
    expect(notify).not.toHaveBeenCalled();

    share.mockRejectedValueOnce(new Error('no sheet'));
    await confirm(t('tester.share'));
    expect(notified().map(n => n.title)).toEqual([t('tester.failed')]);
  });

  test('deletes only after confirmation, then tests the message again', async () => {
    YeterNative.getSamples.mockResolvedValueOnce([SPAM, HAM]);
    await mount();
    await type(MESSAGE);
    await press(t('tester.check'));
    await press(t('tester.clear'));
    expect(alert.mock.calls[0][1]).toBe(t('tester.clearConfirm'));
    await confirm(t('common.cancel'));
    expect(YeterNative.clearSamples).not.toHaveBeenCalled();

    await confirm(t('common.delete'));
    expect(YeterNative.clearSamples).toHaveBeenCalledTimes(1);
    expect(YeterNative.classifyMessage).toHaveBeenCalledTimes(2);
    expect(shown()).toContain(t('tester.samplesEmpty'));
    expect(notified().map(n => n.title)).toEqual([t('tester.cleared')]);
  });

  test('a failed delete keeps the messages', async () => {
    YeterNative.getSamples.mockResolvedValueOnce([SPAM]);
    await mount();
    YeterNative.clearSamples.mockRejectedValueOnce(new Error('locked'));
    await press(t('tester.clear'));
    await confirm(t('common.delete'));
    expect(shown()).toContain(t('tester.samples', { count: 1 }));
    expect(notified().map(n => n.title)).toEqual([t('tester.failed')]);
  });
});
