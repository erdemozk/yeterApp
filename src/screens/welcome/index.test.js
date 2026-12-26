import React from 'react';
import renderer, { act } from 'react-test-renderer';
import { FlatList, Linking, Platform, TouchableOpacity } from 'react-native';
import AsyncStorage from '@react-native-async-storage/async-storage';
import { Notifier } from 'react-native-notifier';
import { WELCOME_SHOWN_KEY } from '_constants';
import { t } from 'utils';
import Welcome from './index';
import { getSlides, isFilterInMessages } from './slides';

let tree;
let version;
let navigation;
let notify;

const mount = async iosVersion => {
  version.mockReturnValue(iosVersion);
  navigation = { replace: jest.fn() };
  await act(async () => {
    tree = renderer.create(<Welcome navigation={navigation} />);
  });
  // The test renderer has no layout, so report the last slide as visible.
  const list = tree.root.findByType(FlatList);
  await act(async () =>
    list.props.onViewableItemsChanged({ viewableItems: [{ index: 3 }] }),
  );
};
const press = label =>
  act(async () =>
    tree.root
      .findAllByType(TouchableOpacity)
      .find(
        node =>
          node.findAll(child => child.props.children === label).length > 0,
      )
      .props.onPress(),
  );

beforeEach(() => {
  jest.useFakeTimers();
  jest.clearAllMocks();
  version = jest.spyOn(Platform, 'Version', 'get');
  notify = jest.spyOn(Notifier, 'showNotification').mockReturnValue(undefined);
});

afterEach(async () => {
  await act(async () => tree?.unmount());
  tree = undefined;
  version.mockRestore();
  notify.mockRestore();
  jest.useRealTimers();
  await AsyncStorage.clear();
});

test.each([
  ['ios', '18.6.2', false],
  ['ios', '17.0', false],
  ['ios', '26.0', true],
  ['ios', '26.1.1', true],
  ['ios', '27.0', true],
  ['ios', undefined, false],
  ['android', 34, false],
])('%s %s has the setting in Messages: %s', (os, value, expected) => {
  expect(isFilterInMessages(os, value)).toBe(expected);
});

test('iOS 18 keeps the Settings steps and their screenshots', () => {
  const slides = getSlides(false);
  expect(slides.map(slide => slide.title)).toEqual([
    t('welcome.welcomeTitle'),
    t('welcome.slide1Title'),
    t('welcome.slide2Title'),
    t('welcome.slide3Title'),
  ]);
  expect(slides.slice(1).every(slide => slide.image)).toBe(true);
});

test('iOS 26 shows the Messages steps without the old screenshots', () => {
  const slides = getSlides(true);
  expect(slides.map(slide => slide.title)).toEqual([
    t('welcome.welcomeTitle'),
    t('welcome.ios26Slide1Title'),
    t('welcome.ios26Slide2Title'),
    t('welcome.ios26Slide3Title'),
  ]);
  expect(slides.some(slide => slide.image)).toBe(false);
});

test('iOS 26: opens Messages and draws no screenshot', async () => {
  await mount('26.1');
  const text = JSON.stringify(tree.toJSON());
  expect(text).toContain(t('welcome.ios26Slide3Desc'));
  expect(text).not.toContain(t('welcome.goToSettings'));
  expect(text).not.toMatch(/image[123]\.png/);
  await press(t('welcome.openMessages'));
  expect(Linking.openURL).toHaveBeenCalledWith('sms:');
  expect(Linking.openSettings).not.toHaveBeenCalled();
});

test('iOS 18: opens Settings through the public API', async () => {
  await mount('18.5');
  const text = JSON.stringify(tree.toJSON());
  expect(text).toContain(t('welcome.slide3Desc'));
  expect(text).toMatch(/image3\.png/);
  await press(t('welcome.goToSettings'));
  expect(Linking.openSettings).toHaveBeenCalledTimes(1);
  expect(Linking.openURL).not.toHaveBeenCalled();
});

test.each([
  ['26.0', 'openURL', 'welcome.openMessages'],
  ['18.0', 'openSettings', 'welcome.goToSettings'],
])('iOS %s: a rejected %s is reported', async (iosVersion, method, label) => {
  Linking[method].mockRejectedValueOnce(new Error('cannot open'));
  await mount(iosVersion);
  await press(t(label));
  expect(notify).toHaveBeenCalledWith(
    expect.objectContaining({
      title: t('tester.failed'),
      description: 'cannot open',
    }),
  );
});

test('get started saves the flag and replaces onboarding with Home', async () => {
  await mount('26.0');
  await press(t('welcome.getStarted'));
  expect(await AsyncStorage.getItem(WELCOME_SHOWN_KEY)).toBe('true');
  expect(navigation.replace).toHaveBeenCalledWith('Home');
});

test('get started still reaches Home when saving the flag fails', async () => {
  AsyncStorage.setItem.mockRejectedValueOnce(new Error('disk full'));
  await mount('26.0');
  await press(t('welcome.getStarted'));
  expect(navigation.replace).toHaveBeenCalledWith('Home');
});
