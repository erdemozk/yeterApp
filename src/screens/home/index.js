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
import { useTheme } from '@hooks';
import { AddButton } from 'elements';
import { defaultList } from '_constants';
import { useFocusEffect } from '@react-navigation/native';
import { t, notifyInfo, notifyError, notifySuccess } from 'utils';
import {
  SelectBar,
  SearchBar,
  WordItem,
  StatsHeader,
  SegmentedControl,
} from 'components';

const { YeterNative } = NativeModules;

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

const HomePage = () => {
  const [mode, setMode] = useState('block');
  const [words, setWords] = useState([]);
  const [stats, setStats] = useState(null);
  const [searchWord, setSearchWord] = useState('');
  const [selectMode, setSelectMode] = useState(false);
  const [selectedWords, setSelectedWords] = useState([]);

  const api = useMemo(() => listApi[mode], [mode]);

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

  const prepareData = useCallback(data => {
    const result = data.map((item, index) => ({ id: index, title: item }));
    setWords(result);
  }, []);

  // Load the list for the active mode; seed the blocklist with defaults on first run.
  const loadList = useCallback(
    async m => {
      try {
        let wordsList = await listApi[m].get();
        if (m === 'block' && wordsList.length === 0) {
          wordsList = await YeterNative.addWords(defaultList);
        }
        prepareData(wordsList);
      } catch (e) {
        notifyError(t('home.initFailed'), e.message);
      }
    },
    [prepareData],
  );

  const loadStats = useCallback(async () => {
    try {
      setStats(await YeterNative.getStats());
    } catch (e) {
      // counters are best-effort; ignore read failures
    }
  }, []);

  // Reload the list (and reset transient UI) whenever the mode switches.
  useEffect(() => {
    setSearchWord('');
    setSelectMode(false);
    setSelectedWords([]);
    // New list starts at the top with the header fully expanded.
    collapsedRef.current = false;
    collapseProgress.setValue(0);
    listRef.current?.scrollToOffset({ offset: 0, animated: false });
    loadList(mode);
  }, [mode, loadList, collapseProgress]);

  // Refresh the blocked counter when the screen regains focus and when the app
  // returns to the foreground — that's when the extension has been filtering.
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
              setStats(await YeterNative.resetStats());
            } catch (e) {
              // ignore
            }
          },
        },
      ]),
    [],
  );

  const addWord = useCallback(
    () =>
      Alert.prompt(
        mode === 'allow' ? t('home.addAllowWordTitle') : t('home.addWordTitle'),
        null,
        async text => {
          if (!text || text.length === 0) {
            return;
          }
          try {
            const lowercasedText = text.toLowerCase();
            const data = await api.add(lowercasedText);
            if (data.length > words.length) {
              notifySuccess(t('home.wordAdded', { word: lowercasedText }));
            } else {
              notifyInfo(t('home.wordExists', { word: lowercasedText }));
            }
            prepareData(data);
          } catch (error) {
            notifyError(t('home.addWordFailed'), error.message);
          }
        },
      ),
    [api, mode, words.length, prepareData],
  );

  const deleteWord = useCallback(
    item =>
      Alert.alert(
        t('common.areYouSure'),
        t('home.deleteWordConfirm', { word: item.title }),
        [
          { text: t('common.cancel'), style: 'cancel' },
          {
            text: t('common.delete'),
            style: 'destructive',
            onPress: async () => {
              try {
                const data = await api.remove(item.title);
                prepareData(data);
                notifyInfo(t('home.wordDeleted', { word: item.title }));
              } catch (e) {
                notifyError(t('home.deleteWordFailed'), e.message);
              }
            },
          },
        ],
      ),
    [api, prepareData],
  );

  const renderItem = useCallback(
    ({ item }) => (
      <WordItem
        item={item}
        mode={mode}
        deleteWord={deleteWord}
        selectMode={selectMode}
        setSelectMode={setSelectMode}
        selectedWords={selectedWords}
        setSelectedWords={setSelectedWords}
      />
    ),
    [mode, deleteWord, selectMode, selectedWords],
  );

  const filteredWords = searchWord
    ? words.filter(word => word.title.includes(searchWord.toLowerCase()))
    : words;

  const segments = [
    { key: 'block', label: t('home.blocklistTab') },
    { key: 'allow', label: t('home.allowlistTab') },
  ];

  const ListEmpty =
    mode === 'allow' && !searchWord ? (
      <Text style={[styles.emptyText, { color: mutedColor }]}>
        {t('home.allowlistEmpty')}
      </Text>
    ) : null;

  return (
    <TouchableWithoutFeedback onPress={Keyboard.dismiss}>
      <SafeAreaView style={{ flex: 1, backgroundColor }}>
        <StatsHeader
          stats={stats}
          onReset={handleResetStats}
          collapseProgress={collapseProgress}
        />
        <SegmentedControl segments={segments} value={mode} onChange={setMode} />
        {selectMode ? (
          <SelectBar
            words={words}
            prepareData={prepareData}
            removeWords={api.removeMany}
            setSelectMode={setSelectMode}
            selectedWords={selectedWords}
            setSelectedWords={setSelectedWords}
          />
        ) : (
          <SearchBar searchWord={searchWord} setSearchWord={setSearchWord} />
        )}
        <FlatList
          ref={listRef}
          style={{ flex: 1 }}
          contentContainerStyle={{
            paddingTop: 10,
            paddingBottom: 100,
            flexGrow: 1,
          }}
          data={filteredWords}
          renderItem={renderItem}
          keyExtractor={item => item.id.toString()}
          onScroll={handleScroll}
          scrollEventThrottle={16}
          onScrollBeginDrag={Keyboard.dismiss}
          ListEmptyComponent={ListEmpty}
        />
        <AddButton onPress={addWord} />
      </SafeAreaView>
    </TouchableWithoutFeedback>
  );
};

const styles = {
  emptyText: {
    fontSize: 14,
    lineHeight: 20,
    textAlign: 'center',
    paddingHorizontal: 28,
    paddingTop: 24,
  },
};

export default HomePage;
