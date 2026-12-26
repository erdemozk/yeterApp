import React, {
  useRef,
  useState,
  useEffect,
  useCallback,
  useMemo,
} from 'react';
import {
  Alert,
  Text,
  Easing,
  Animated,
  AppState,
  Keyboard,
  FlatList,
  SafeAreaView,
  NativeModules,
  TouchableWithoutFeedback,
} from 'react-native';
import style from './style';
import createSequence from './sequence';
import { fold, lowercase } from './text';
import { useTheme } from '@hooks';
import { AddButton } from 'elements';
import { useFocusEffect } from '@react-navigation/native';
import { defaultList, retiredDefaults, DEFAULTS_VERSION } from '_constants';
import { t, notifyInfo, notifyError, notifySuccess } from 'utils';
import {
  LinkRow,
  SelectBar,
  SearchBar,
  WordItem,
  StatsHeader,
  SegmentedControl,
} from 'components';

const { YeterNative } = NativeModules;

const MIN_WORD_LENGTH = 2;

// Two lists share the same UI; only the native methods they call differ.
// `block` -> the spam blocklist, `allow` -> the safe-word allowlist.
const listApi = {
  block: {
    get: () => YeterNative.getWords(),
    add: word => YeterNative.addWord(word),
    remove: word => YeterNative.removeWord(word),
    removeMany: words => YeterNative.removeWords(words),
  },
  allow: {
    get: () => YeterNative.getAllowWords(),
    add: word => YeterNative.addAllowWord(word),
    remove: word => YeterNative.removeAllowWord(word),
    removeMany: words => YeterNative.removeAllowWords(words),
  },
};

const HomePage = ({ navigation }) => {
  const [mode, setMode] = useState('block');
  // One slot per list, null until loaded. A result always lands in the slot of
  // the list it was requested for, so a late one can't show under the other tab.
  const [lists, setLists] = useState({ block: null, allow: null });
  const [stats, setStats] = useState(null);
  const [searchWord, setSearchWord] = useState('');
  // The selected words, or null when not in select mode.
  const [selected, setSelected] = useState(null);

  // Mirrors `mode` for async work that finishes after a tab switch.
  const modeRef = useRef(mode);
  const seedRef = useRef(null);
  const [sequences] = useState(() => ({
    block: createSequence(),
    allow: createSequence(),
    stats: createSequence(),
  }));

  const backgroundColor = useTheme('background');
  const mutedColor = useTheme('textColor');

  // Drives the StatsHeader minimize animation. 0 = full hero, 1 = slim pinned
  // bar. We toggle it past a scroll threshold (with hysteresis so it can't
  // flicker) rather than scrubbing it 1:1 with the finger — that would move the
  // list twice as fast as the drag. A ref mirrors the state so the scroll
  // handler stays cheap (no re-render per frame).
  const listRef = useRef(null);
  const collapseProgress = useRef(new Animated.Value(0)).current;
  const collapsedRef = useRef(false);

  const setCollapsed = useCallback(
    next => {
      if (collapsedRef.current === next) {
        return;
      }
      collapsedRef.current = next;
      Animated.timing(collapseProgress, {
        toValue: next ? 1 : 0,
        duration: 280,
        easing: Easing.bezier(0.25, 0.1, 0.25, 1),
        useNativeDriver: false, // animates the card's height
      }).start();
    },
    [collapseProgress],
  );

  const handleScroll = useCallback(
    e => {
      const y = e.nativeEvent.contentOffset.y;
      if (y > 40) {
        setCollapsed(true);
      } else if (y < 8) {
        setCollapsed(false);
      }
    },
    [setCollapsed],
  );

  // Stores the defaults on first install and drops retired ones after an
  // update; the native side leaves a list the user emptied alone. Runs once,
  // and never rejects so the list still loads if it fails.
  const seedDefaults = useCallback(() => {
    if (!seedRef.current) {
      seedRef.current = YeterNative.seedDefaults(
        defaultList,
        retiredDefaults,
        DEFAULTS_VERSION,
      )
        .then(({ removed }) => {
          if (removed.length > 0) {
            notifyInfo(
              t('home.defaultsUpdated'),
              t('home.defaultsUpdatedDetail', { words: removed.join(', ') }),
            );
          }
        })
        .catch(e => notifyError(t('home.initFailed'), e.message));
    }
    return seedRef.current;
  }, []);

  // Every native call that returns a list goes through here.
  const updateList = useCallback(
    (m, request) =>
      sequences[m](request, words =>
        setLists(current => ({ ...current, [m]: words })),
      ),
    [sequences],
  );

  const loadList = useCallback(
    async m => {
      try {
        if (m === 'block') {
          await seedDefaults();
        }
        await updateList(m, listApi[m].get);
      } catch (e) {
        notifyError(t('home.initFailed'), e.message);
      }
    },
    [seedDefaults, updateList],
  );

  // Waits for seeding so a first launch doesn't report 0 blocked words.
  const loadStats = useCallback(async () => {
    try {
      await seedDefaults();
      await sequences.stats(() => YeterNative.getStats(), setStats);
    } catch (e) {
      // stats are best-effort; ignore read failures
    }
  }, [seedDefaults, sequences]);

  const changeMode = useCallback(next => {
    if (next === modeRef.current) {
      return;
    }
    modeRef.current = next;
    setMode(next);
    setSearchWord('');
    setSelected(null);
  }, []);

  useEffect(() => {
    // New list starts at the top with the header fully expanded.
    collapsedRef.current = false;
    collapseProgress.setValue(0);
    listRef.current?.scrollToOffset({ offset: 0, animated: false });
    loadList(mode);
  }, [mode, loadList, collapseProgress]);

  // The Tester screen and the report extension can add samples while Home is
  // out of sight, so refresh on focus and when the app becomes active.
  useFocusEffect(
    useCallback(() => {
      loadStats();
    }, [loadStats]),
  );

  useEffect(() => {
    const sub = AppState.addEventListener('change', state => {
      if (state === 'active') {
        loadStats();
      }
    });
    return () => sub.remove();
  }, [loadStats]);

  const handleResetStats = useCallback(
    () =>
      Alert.alert(t('common.areYouSure'), t('stats.resetConfirm'), [
        { text: t('common.cancel'), style: 'cancel' },
        {
          text: t('common.reset'),
          style: 'destructive',
          onPress: async () => {
            try {
              await sequences.stats(() => YeterNative.resetStats(), setStats);
            } catch (e) {
              // ignore
            }
          },
        },
      ]),
    [sequences],
  );

  const addWord = useCallback(
    () =>
      Alert.prompt(
        mode === 'allow' ? t('home.addAllowWordTitle') : t('home.addWordTitle'),
        null,
        async text => {
          const word = lowercase(text ?? '').trim();
          // Matching treats "_" as a space, so neither counts as a character.
          if (word.replace(/[\s_]/g, '').length < MIN_WORD_LENGTH) {
            notifyInfo(t('home.wordTooShort'));
            return;
          }
          try {
            // The native side detects duplicates on normalized text, so only a
            // longer list proves that this word was added.
            const before = await listApi[mode].get();
            const after = await updateList(mode, () => listApi[mode].add(word));
            if (after.length > before.length) {
              notifySuccess(t('home.wordAdded', { word }));
            } else {
              const listed = after.find(item => fold(item) === fold(word));
              notifyInfo(t('home.wordExists', { word: listed ?? word }));
            }
            loadStats();
          } catch (e) {
            notifyError(t('home.addWordFailed'), e.message);
          }
        },
      ),
    [mode, updateList, loadStats],
  );

  const deleteWord = useCallback(
    word =>
      Alert.alert(
        t('common.areYouSure'),
        t('home.deleteWordConfirm', { word }),
        [
          { text: t('common.cancel'), style: 'cancel' },
          {
            text: t('common.delete'),
            style: 'destructive',
            onPress: async () => {
              try {
                await updateList(mode, () => listApi[mode].remove(word));
                notifyInfo(t('home.wordDeleted', { word }));
                loadStats();
              } catch (e) {
                notifyError(t('home.deleteWordFailed'), e.message);
              }
            },
          },
        ],
      ),
    [mode, updateList, loadStats],
  );

  const deleteSelected = () =>
    Alert.alert(t('common.areYouSure'), t('select.deleteSelectedConfirm'), [
      { text: t('common.cancel'), style: 'cancel' },
      {
        text: t('common.delete'),
        style: 'destructive',
        onPress: async () => {
          try {
            await updateList(mode, () => listApi[mode].removeMany(selected));
            if (modeRef.current === mode) {
              setSelected(null);
            }
            notifyInfo(t('select.wordsDeleted'));
            loadStats();
          } catch (e) {
            notifyError(t('select.deleteWordsFailed'), e.message);
          }
        },
      },
    ]);

  const startSelecting = useCallback(word => setSelected([word]), []);

  const toggleSelected = useCallback(
    word =>
      setSelected(
        current =>
          current &&
          (current.includes(word)
            ? current.filter(item => item !== word)
            : [...current, word]),
      ),
    [],
  );

  const words = lists[mode];
  const visibleWords = useMemo(() => {
    const query = fold(searchWord);
    return (words ?? []).filter(word => fold(word).includes(query));
  }, [words, searchWord]);

  const allSelected =
    selected !== null &&
    visibleWords.length > 0 &&
    visibleWords.every(word => selected.includes(word));

  const renderItem = useCallback(
    ({ item }) => (
      <WordItem
        word={item}
        mode={mode}
        selectMode={selected !== null}
        isSelected={selected !== null && selected.includes(item)}
        onDelete={deleteWord}
        onToggle={toggleSelected}
        onStartSelecting={startSelecting}
      />
    ),
    [mode, selected, deleteWord, toggleSelected, startSelecting],
  );

  const segments = [
    { key: 'block', label: t('home.blocklistTab') },
    { key: 'allow', label: t('home.allowlistTab') },
  ];

  const ListEmpty =
    mode === 'allow' && words && !searchWord ? (
      <Text style={[style.emptyText, { color: mutedColor }]}>
        {t('home.allowlistEmpty')}
      </Text>
    ) : null;

  return (
    <TouchableWithoutFeedback onPress={Keyboard.dismiss}>
      <SafeAreaView style={[style.screen, { backgroundColor }]}>
        <StatsHeader
          stats={stats}
          onReset={handleResetStats}
          collapseProgress={collapseProgress}
        />
        <LinkRow
          icon="message-text-outline"
          label={t('home.testMessage')}
          onPress={() => navigation.navigate('Tester')}
        />
        <SegmentedControl
          segments={segments}
          value={mode}
          onChange={changeMode}
        />
        {selected ? (
          <SelectBar
            count={selected.length}
            allSelected={allSelected}
            onToggleAll={() => setSelected(allSelected ? [] : visibleWords)}
            onDelete={deleteSelected}
            onClose={() => setSelected(null)}
          />
        ) : (
          <SearchBar searchWord={searchWord} setSearchWord={setSearchWord} />
        )}
        <FlatList
          ref={listRef}
          style={style.list}
          contentContainerStyle={style.listContent}
          data={visibleWords}
          renderItem={renderItem}
          keyExtractor={word => word}
          onScroll={handleScroll}
          scrollEventThrottle={16}
          onScrollBeginDrag={Keyboard.dismiss}
          ListEmptyComponent={ListEmpty}
        />
        <AddButton
          onPress={addWord}
          label={
            mode === 'allow'
              ? t('home.addAllowWordTitle')
              : t('home.addWordTitle')
          }
        />
      </SafeAreaView>
    </TouchableWithoutFeedback>
  );
};

export default HomePage;
