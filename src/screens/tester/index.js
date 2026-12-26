import React, { useCallback, useEffect, useRef, useState } from 'react';
import {
  AccessibilityInfo,
  Alert,
  AppState,
  Keyboard,
  KeyboardAvoidingView,
  NativeModules,
  Platform,
  SafeAreaView,
  ScrollView,
  Share,
  Text,
  TextInput,
  TouchableOpacity,
  View,
} from 'react-native';
import { useTheme } from '@hooks';
import { t, notifyError, notifyInfo, notifySuccess } from 'utils';
import Icon from 'react-native-vector-icons/MaterialCommunityIcons';
import describeResult from './describeResult';
import styles from './style';

const { YeterNative } = NativeModules;

const showFailure = e => notifyError(t('tester.failed'), e?.message);

// Tinted button: the icon carries the colour, the label stays in the text
// colour so it is readable on the soft background in both themes.
const SoftButton = ({ icon, label, color, background, onPress }) => {
  const textColor = useTheme('text');
  return (
    <TouchableOpacity
      accessibilityRole="button"
      style={[styles.softButton, { backgroundColor: background }]}
      onPress={onPress}>
      <Icon name={icon} size={18} color={color} style={styles.buttonIcon} />
      <Text style={[styles.softButtonText, { color: textColor }]}>{label}</Text>
    </TouchableOpacity>
  );
};

// Shows what the filter would do with a message, and lets the user correct it.
const TesterPage = ({ navigation }) => {
  const [text, setText] = useState('');
  const [result, setResult] = useState(null);
  const [samples, setSamples] = useState([]);

  const backgroundColor = useTheme('background');
  const cardBackground = useTheme('touchBackground');
  const borderColor = useTheme('touchBorder');
  const textColor = useTheme('text');
  const mutedColor = useTheme('textColor');
  const accentColor = useTheme('selectedColor');
  const accentSoft = useTheme('accentSoft');
  const danger = useTheme('danger');
  const dangerSoft = useTheme('dangerSoft');
  const success = useTheme('success');
  const successSoft = useTheme('successSoft');

  const cardStyle = [
    styles.card,
    { backgroundColor: cardBackground, borderColor },
  ];
  const isBlank = text.trim().length === 0;

  // Bumped by every test and every edit; an answer is shown only if nothing
  // newer has happened since it was asked for.
  const requestId = useRef(0);
  const latestText = useRef('');

  // The report extension adds samples while the app is in the background.
  useEffect(() => {
    const loadSamples = async () => {
      try {
        setSamples(await YeterNative.getSamples());
      } catch (e) {
        showFailure(e);
      }
    };
    loadSamples();
    const sub = AppState.addEventListener('change', state => {
      if (state === 'active') {
        loadSamples();
      }
    });
    return () => sub.remove();
  }, []);

  const changeText = useCallback(value => {
    requestId.current += 1;
    latestText.current = value;
    setText(value);
    setResult(null);
  }, []);

  const classify = useCallback(async message => {
    requestId.current += 1;
    const id = requestId.current;
    try {
      const answer = await YeterNative.classifyMessage(message);
      if (id !== requestId.current) {
        return;
      }
      setResult(answer);
      const verdict = t(answer.isJunk ? 'tester.junk' : 'tester.allow');
      AccessibilityInfo.announceForAccessibility(
        `${verdict}. ${describeResult(answer)}`,
      );
    } catch (e) {
      if (id === requestId.current) {
        setResult(null);
        showFailure(e);
      }
    }
  }, []);

  // After the samples changed, show the new verdict unless the user has moved
  // on to another message in the meantime.
  const retest = useCallback(
    async message => {
      if (latestText.current === message) {
        await classify(message);
      }
    },
    [classify],
  );

  const onTest = useCallback(() => {
    Keyboard.dismiss();
    classify(text);
  }, [classify, text]);

  const teach = useCallback(
    async label => {
      try {
        setSamples(await YeterNative.addSample(text, label));
      } catch (e) {
        showFailure(e);
        return;
      }
      notifySuccess(t('tester.saved'));
      await retest(text);
    },
    [retest, text],
  );

  // Same shape as yeterMLData.json, so shared messages can be added to it.
  const shareSamples = useCallback(
    () =>
      Alert.alert(t('common.areYouSure'), t('tester.shareConfirm'), [
        { text: t('common.cancel'), style: 'cancel' },
        {
          text: t('tester.share'),
          onPress: async () => {
            const data = samples.map(sample => ({
              text: sample.text,
              label: sample.label,
            }));
            try {
              // Resolves (does not reject) when the user closes the sheet.
              await Share.share({ message: JSON.stringify(data, null, 2) });
            } catch (e) {
              showFailure(e);
            }
          },
        },
      ]),
    [samples],
  );

  const clearSamples = useCallback(
    () =>
      Alert.alert(t('common.areYouSure'), t('tester.clearConfirm'), [
        { text: t('common.cancel'), style: 'cancel' },
        {
          text: t('common.delete'),
          style: 'destructive',
          onPress: async () => {
            try {
              setSamples(await YeterNative.clearSamples());
            } catch (e) {
              showFailure(e);
              return;
            }
            notifyInfo(t('tester.cleared'));
            if (result) {
              await retest(text);
            }
          },
        },
      ]),
    [result, retest, text],
  );

  // KeyboardAvoidingView measures itself against its parent, so it has to be
  // the outermost view for the keyboard overlap to be computed correctly.
  return (
    <KeyboardAvoidingView
      style={[styles.screen, { backgroundColor }]}
      behavior={Platform.OS === 'ios' ? 'padding' : undefined}>
      <SafeAreaView style={styles.screen}>
        <View style={styles.header}>
          <TouchableOpacity
            accessibilityRole="button"
            accessibilityLabel={t('tester.back')}
            style={styles.back}
            onPress={() => navigation.goBack()}>
            <Icon name="chevron-left" size={32} color={accentColor} />
          </TouchableOpacity>
          <Text
            accessibilityRole="header"
            style={[styles.title, { color: textColor }]}>
            {t('tester.title')}
          </Text>
        </View>
        <ScrollView
          contentContainerStyle={styles.content}
          keyboardDismissMode="on-drag"
          keyboardShouldPersistTaps="handled">
          <Text style={[styles.intro, { color: mutedColor }]}>
            {t('tester.intro')}
          </Text>
          <TextInput
            multiline
            // The message is tested as written. Autocorrect could also change
            // it when the keyboard closes, which would discard the answer.
            autoCorrect={false}
            spellCheck={false}
            value={text}
            onChangeText={changeText}
            placeholder={t('tester.placeholder')}
            placeholderTextColor={mutedColor}
            accessibilityLabel={t('tester.placeholder')}
            style={[
              styles.input,
              {
                backgroundColor: cardBackground,
                borderColor,
                color: textColor,
              },
            ]}
          />
          <TouchableOpacity
            accessibilityRole="button"
            accessibilityState={{ disabled: isBlank }}
            disabled={isBlank}
            style={[
              styles.testButton,
              { backgroundColor: accentColor },
              isBlank && styles.disabled,
            ]}
            onPress={onTest}>
            <Text style={styles.testButtonText}>{t('tester.check')}</Text>
          </TouchableOpacity>

          {result && (
            <View style={cardStyle}>
              <View style={styles.verdict}>
                <View
                  style={[
                    styles.badge,
                    {
                      backgroundColor: result.isJunk ? dangerSoft : successSoft,
                    },
                  ]}>
                  <Icon
                    name={result.isJunk ? 'alert-octagon' : 'check-circle'}
                    size={24}
                    color={result.isJunk ? danger : success}
                  />
                </View>
                <View style={styles.verdictText}>
                  <Text style={[styles.cardTitle, { color: textColor }]}>
                    {t(result.isJunk ? 'tester.junk' : 'tester.allow')}
                  </Text>
                  <Text style={[styles.detail, { color: mutedColor }]}>
                    {describeResult(result)}
                  </Text>
                </View>
              </View>
              <View
                style={[styles.divider, { backgroundColor: borderColor }]}
              />
              <Text style={[styles.question, { color: textColor }]}>
                {t('tester.teachTitle')}
              </Text>
              <View style={styles.buttonRow}>
                <SoftButton
                  icon="alert-octagon"
                  label={t('tester.markSpam')}
                  color={danger}
                  background={dangerSoft}
                  onPress={() => teach('positive')}
                />
                <SoftButton
                  icon="check-circle"
                  label={t('tester.markHam')}
                  color={success}
                  background={successSoft}
                  onPress={() => teach('negative')}
                />
              </View>
            </View>
          )}

          <View style={cardStyle}>
            <Text style={[styles.question, { color: textColor }]}>
              {samples.length > 0
                ? t('tester.samples', { count: samples.length })
                : t('tester.samplesEmpty')}
            </Text>
            <Text style={[styles.detail, { color: mutedColor }]}>
              {t('tester.privacy')}
            </Text>
            {samples.length > 0 && (
              <View style={styles.buttonRow}>
                <SoftButton
                  icon="share-variant"
                  label={t('tester.share')}
                  color={accentColor}
                  background={accentSoft}
                  onPress={shareSamples}
                />
                <SoftButton
                  icon="trash-can-outline"
                  label={t('tester.clear')}
                  color={danger}
                  background={dangerSoft}
                  onPress={clearSamples}
                />
              </View>
            )}
          </View>
        </ScrollView>
      </SafeAreaView>
    </KeyboardAvoidingView>
  );
};

export default TesterPage;
