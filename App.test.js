import React from 'react';
import renderer, { act } from 'react-test-renderer';
import { FlatList, TouchableOpacity } from 'react-native';
import AsyncStorage from '@react-native-async-storage/async-storage';
import App from './App';
import { WELCOME_SHOWN_KEY } from '_constants';
import { t } from 'utils';

const renderApp = async () => {
  let tree;
  await act(async () => {
    tree = renderer.create(<App />);
  });
  return tree;
};

afterEach(() => AsyncStorage.clear());

test('first launch opens the welcome screen', async () => {
  const tree = await renderApp();
  expect(JSON.stringify(tree.toJSON())).toContain(t('welcome.welcomeTitle'));
  await act(async () => tree.unmount());
});

test('later launches open the home screen', async () => {
  await AsyncStorage.setItem(WELCOME_SHOWN_KEY, 'true');
  const tree = await renderApp();
  expect(JSON.stringify(tree.toJSON())).toContain(t('home.blocklistTab'));
  await act(async () => tree.unmount());
});

test('get started leaves only Home in the stack', async () => {
  const tree = await renderApp();
  await act(async () =>
    tree.root
      .findByType(FlatList)
      .props.onViewableItemsChanged({ viewableItems: [{ index: 3 }] }),
  );
  await act(async () =>
    tree.root
      .findAllByType(TouchableOpacity)
      .find(
        node =>
          node.findAll(
            child => child.props.children === t('welcome.getStarted'),
          ).length > 0,
      )
      .props.onPress(),
  );
  // navigate() would keep Welcome mounted underneath, reachable by swiping back.
  const screens = JSON.stringify(tree.toJSON());
  expect(screens).toContain(t('home.blocklistTab'));
  expect(screens).not.toContain(t('welcome.welcomeTitle'));
  await act(async () => tree.unmount());
});
